#!/usr/bin/env python3
"""Local Tracy TCP <-> wasm WebSocket bridge.

wasm Tracy 客户端无法在浏览器里监听/拨号 TCP，因此由本脚本承担“TCP 端点”角色，
并通过 WebSocket 与浏览器宿主（webnet_worker.js）交换字节流：

  - TCP 监听 ``127.0.0.1:8086``（Tracy 默认数据端口）：``tracy_receiver.py``（接收端）
    主动连到这里；
  - WebSocket 服务 ``127.0.0.1:8011``：
      * ``/tracy``                —— 监听通道：接收端接入后下发 {"event":"accept"}，
                                      二进制帧承载收发字节流，断开时 {"event":"close"}
      * ``/tracy-connect?host=&port=`` —— 出站连接通道（对应 std 侧 three_tracy_connect）

协议（文本帧为 JSON 控制消息，二进制帧为原始字节）：
  服务端 -> 客户端
    {"event":"accept"} / {"event":"close"}            监听通道：接收端接入 / 断开
    {"event":"connect","ok":true|false}               出站通道：TCP 拨号结果
  客户端 -> 服务端
    二进制帧                                          写入当前 TCP 连接
    {"op":"close-conn"}                               关闭当前接收端连接（监听通道保持）

用法：
    python scripts/tracy_wasm_bridge.py
    python scripts/tracy_wasm_bridge.py --tcp-port 8086 --http-port 8011

Then run the analyzer in another terminal:
    python scripts/tracy_receiver.py --port 8086 --out captures/run1
"""

import argparse
import base64
import hashlib
import json
import socket
import struct
import threading
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import parse_qs, urlparse

WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"


def ws_accept_key(key):
    digest = hashlib.sha1((key + WS_GUID).encode("ascii")).digest()
    return base64.b64encode(digest).decode("ascii")


class WsClosed(Exception):
    pass


class WsConn:
    """极简 WebSocket 服务端连接（stdlib-only）。"""

    def __init__(self, sock):
        self.sock = sock
        self._send_lock = threading.Lock()
        self._closed = False

    def _recv_exact(self, n):
        buf = bytearray()
        while len(buf) < n:
            chunk = self.sock.recv(n - len(buf))
            if not chunk:
                raise WsClosed("eof")
            buf.extend(chunk)
        return bytes(buf)

    def _read_frame(self):
        b0, b1 = self._recv_exact(2)
        fin = (b0 >> 7) & 1
        opcode = b0 & 0x0F
        masked = (b1 >> 7) & 1
        length = b1 & 0x7F
        if length == 126:
            length = struct.unpack(">H", self._recv_exact(2))[0]
        elif length == 127:
            length = struct.unpack(">Q", self._recv_exact(8))[0]
        mask = self._recv_exact(4) if masked else b""
        payload = bytearray(self._recv_exact(length)) if length else bytearray()
        if masked:
            for i in range(len(payload)):
                payload[i] ^= mask[i & 3]
        return fin, opcode, bytes(payload)

    def _send_frame(self, opcode, payload):
        header = bytearray()
        header.append(0x80 | (opcode & 0x0F))
        n = len(payload)
        if n < 126:
            header.append(n)
        elif n <= 0xFFFF:
            header.append(126)
            header.extend(struct.pack(">H", n))
        else:
            header.append(127)
            header.extend(struct.pack(">Q", n))
        with self._send_lock:
            if self._closed:
                return False
            try:
                self.sock.sendall(bytes(header) + payload)
                return True
            except OSError:
                self._closed = True
                return False

    def send_text(self, text):
        return self._send_frame(0x1, text.encode("utf-8"))

    def send_json(self, obj):
        return self.send_text(json.dumps(obj, separators=(",", ":")))

    def send_binary(self, data):
        return self._send_frame(0x2, bytes(data))

    def send_pong(self, payload):
        return self._send_frame(0xA, payload)

    def send_close(self, code=1000):
        try:
            self._send_frame(0x8, struct.pack(">H", code))
        except OSError:
            pass

    def close(self):
        self._closed = True
        try:
            self.sock.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass
        try:
            self.sock.close()
        except OSError:
            pass

    def recv_message(self):
        """读取一条完整消息（处理分片与控制帧），返回 (opcode, payload)。"""
        opcode = None
        fragments = bytearray()
        while True:
            fin, op, payload = self._read_frame()
            if op == 0x8:  # close
                self.send_close()
                raise WsClosed("close frame")
            if op == 0x9:  # ping
                self.send_pong(payload)
                continue
            if op == 0xA:  # pong
                continue
            if op in (0x1, 0x2):
                opcode = op
                fragments = bytearray(payload)
            elif op == 0x0 and opcode is not None:
                fragments.extend(payload)
            else:
                continue
            if fin:
                return opcode, bytes(fragments)


class BridgeState:
    def __init__(self):
        self.lock = threading.Lock()
        self.channel = None            # 监听通道（WsConn）
        self.receiver = None           # 当前接收端 TCP socket
        self.pending_receiver = None   # 监听通道尚未接入时先到的接收端

    # ---- 监听通道生命周期 ----
    def attach_channel(self, conn):
        with self.lock:
            old = self.channel
            self.channel = conn
            pending = self.pending_receiver
            self.pending_receiver = None
            if pending is not None:
                self.receiver = pending
        if old is not None and old is not conn:
            try:
                old.close()
            except OSError:
                pass
        if pending is not None:
            conn.send_json({"event": "accept"})
            threading.Thread(target=self._pump_receiver, args=(pending, conn), daemon=True).start()

    def detach_channel(self, conn):
        receiver = None
        with self.lock:
            if self.channel is conn:
                self.channel = None
                receiver = self.receiver
                self.receiver = None
        if receiver is not None:
            try:
                receiver.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass
            try:
                receiver.close()
            except OSError:
                pass

    # ---- 接收端 TCP 生命周期 ----
    def accept_receiver(self, sock):
        with self.lock:
            conn = self.channel
            if conn is None:
                if self.pending_receiver is not None:
                    try:
                        self.pending_receiver.close()
                    except OSError:
                        pass
                self.pending_receiver = sock
                print("[tracy-bridge] receiver connected (waiting for wasm channel)", flush=True)
                return
            if self.receiver is not None:
                try:
                    self.receiver.close()
                except OSError:
                    pass
            self.receiver = sock
        print("[tracy-bridge] receiver connected -> channel", flush=True)
        conn.send_json({"event": "accept"})
        threading.Thread(target=self._pump_receiver, args=(sock, conn), daemon=True).start()

    def _pump_receiver(self, sock, conn):
        """接收端 TCP -> WebSocket 二进制帧。"""
        try:
            while True:
                chunk = sock.recv(65536)
                if not chunk:
                    break
                if not conn.send_binary(chunk):
                    break
        except OSError:
            pass
        finally:
            with self.lock:
                is_current = self.receiver is sock
                if is_current:
                    self.receiver = None
            try:
                sock.close()
            except OSError:
                pass
            if is_current and not conn._closed:
                conn.send_json({"event": "close"})
                print("[tracy-bridge] receiver disconnected", flush=True)

    # ---- 客户端 -> TCP ----
    def client_send_to_receiver(self, data):
        with self.lock:
            sock = self.receiver
        if sock is None:
            return False
        try:
            sock.sendall(data)
            return True
        except OSError:
            return False

    def close_current_receiver(self):
        with self.lock:
            sock = self.receiver
            self.receiver = None
        if sock is not None:
            try:
                sock.shutdown(socket.SHUT_RDWR)
            except OSError:
                pass
            try:
                sock.close()
            except OSError:
                pass


def serve_listen_channel(state, ws):
    """处理 /tracy 监听通道的客户端消息。"""
    state.attach_channel(ws)
    try:
        while True:
            opcode, payload = ws.recv_message()
            if opcode == 0x2:  # binary -> receiver
                state.client_send_to_receiver(payload)
            elif opcode == 0x1:  # text control
                try:
                    msg = json.loads(payload.decode("utf-8"))
                except (ValueError, UnicodeDecodeError):
                    continue
                if msg.get("op") == "close-conn":
                    state.close_current_receiver()
    except (WsClosed, OSError):
        pass
    finally:
        state.detach_channel(ws)
        ws.close()


def serve_connect_channel(ws, host, port):
    """处理 /tracy-connect 出站通道：拨号 TCP 后双向透传。"""
    try:
        tcp = socket.create_connection((host, port), timeout=5.0)
        tcp.settimeout(None)
    except OSError as exc:
        ws.send_json({"event": "connect", "ok": False, "message": str(exc)})
        return
    ws.send_json({"event": "connect", "ok": True})
    stop = threading.Event()

    def pump_out():
        try:
            while not stop.is_set():
                chunk = tcp.recv(65536)
                if not chunk:
                    break
                if not ws.send_binary(chunk):
                    break
        except OSError:
            pass
        finally:
            stop.set()
            try:
                tcp.close()
            except OSError:
                pass

    threading.Thread(target=pump_out, daemon=True).start()
    try:
        while not stop.is_set():
            opcode, payload = ws.recv_message()
            if opcode == 0x2:
                try:
                    tcp.sendall(payload)
                except OSError:
                    break
    except (WsClosed, OSError):
        pass
    finally:
        stop.set()
        try:
            tcp.shutdown(socket.SHUT_RDWR)
        except OSError:
            pass
        try:
            tcp.close()
        except OSError:
            pass
        ws.close()


def tcp_accept_loop(state, host, port, stop):
    server = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    server.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    server.bind((host, port))
    server.listen(4)
    server.settimeout(0.5)
    print("[tracy-bridge] TCP listening on %s:%d (receiver connects here)" % (host, port), flush=True)
    try:
        while not stop.is_set():
            try:
                conn, addr = server.accept()
            except socket.timeout:
                continue
            except OSError:
                break
            print("[tracy-bridge] tcp peer: %s:%d" % (addr[0], addr[1]), flush=True)
            state.accept_receiver(conn)
    finally:
        server.close()


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"
    state = None

    def log_message(self, fmt, *args):
        return

    def do_GET(self):
        parsed = urlparse(self.path)
        upgrade = (self.headers.get("Upgrade") or "").lower()
        if upgrade == "websocket" and parsed.path in ("/tracy", "/tracy-connect"):
            self._serve_ws(parsed)
            return
        body = b"tracy-wasm-bridge (websocket)\n"
        self.send_response(200)
        self.send_header("Content-Type", "text/plain; charset=utf-8")
        self.send_header("Content-Length", str(len(body)))
        self.send_header("Cache-Control", "no-store")
        self.end_headers()
        self.wfile.write(body)

    def _serve_ws(self, parsed):
        key = self.headers.get("Sec-WebSocket-Key")
        if not key:
            self.send_error(400, "missing Sec-WebSocket-Key")
            return
        accept = ws_accept_key(key.strip())
        self.send_response(101, "Switching Protocols")
        self.send_header("Upgrade", "websocket")
        self.send_header("Connection", "Upgrade")
        self.send_header("Sec-WebSocket-Accept", accept)
        self.end_headers()
        self.wfile.flush()
        self.close_connection = True
        ws = WsConn(self.connection)

        if parsed.path == "/tracy":
            serve_listen_channel(self.state, ws)
            return

        query = parse_qs(parsed.query)
        host = (query.get("host") or ["127.0.0.1"])[0]
        try:
            port = int((query.get("port") or ["8086"])[0])
        except ValueError:
            port = 8086
        serve_connect_channel(ws, host, port)


def main():
    ap = argparse.ArgumentParser(description="Tracy wasm TCP <-> WebSocket bridge")
    ap.add_argument("--tcp-host", default="127.0.0.1")
    ap.add_argument("--tcp-port", type=int, default=8086)
    ap.add_argument("--http-host", default="127.0.0.1")
    ap.add_argument("--http-port", "--ws-port", dest="http_port", type=int, default=8011)
    args = ap.parse_args()

    state = BridgeState()
    Handler.state = state
    stop = threading.Event()
    threading.Thread(
        target=tcp_accept_loop,
        args=(state, args.tcp_host, args.tcp_port, stop),
        daemon=True,
    ).start()

    server = ThreadingHTTPServer((args.http_host, args.http_port), Handler)
    print("[tracy-bridge] WebSocket listening on ws://%s:%d/tracy (wasm connects here)"
          % (args.http_host, args.http_port), flush=True)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        stop.set()
        server.server_close()
        state.close_current_receiver()
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
