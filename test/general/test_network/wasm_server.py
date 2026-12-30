#!/usr/bin/env python3
# -*- coding: utf-8 -*-
"""Local counterpart server for test_network's wasm32-wasi entry (stdlib only).

WASI/browser has no raw TCP/UDP sockets and cannot create TcpServerSocket in the
guest, so main_wasi.cj talks to this host-side server through the engine host
bridges (three_web_http_request / three_web_ws_*):

  - HTTP on 127.0.0.1:18766  : every request answers 200 with the fixed JSON
                               body {"ok":true,"echo":"from_three_http"}
  - WebSocket echo on 8765   : echoes every text/binary message unchanged

run_general_tests_wasm.py (in the parent three.cj directory) starts this script automatically before
running test/general/test_network and stops it afterwards. Run it manually with:

  python test/general/test_network/wasm_server.py
"""

import base64
import hashlib
import http.server
import socket
import struct
import sys
import threading

HTTP_PORT = 18766
WS_PORT = 8765
HTTP_BODY = b'{"ok":true,"echo":"from_three_http"}'
WS_GUID = "258EAFA5-E914-47DA-95CA-C5AB0DC85B11"


# =============================================================================
# HTTP（固定响应）
# =============================================================================


class FixedHandler(http.server.BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def _respond(self):
        # 丢弃请求体，避免 keep-alive 连接上残留数据
        length = int(self.headers.get("Content-Length") or 0)
        if length > 0:
            self.rfile.read(length)
        self.send_response(200)
        self.send_header("Content-Type", "application/json")
        self.send_header("Content-Length", str(len(HTTP_BODY)))
        self.send_header("X-Test-Server", "three-cj-wasm")
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Connection", "close")
        self.end_headers()
        self.wfile.write(HTTP_BODY)

    def do_GET(self):
        self._respond()

    def do_POST(self):
        self._respond()

    def do_PUT(self):
        self._respond()

    def do_PATCH(self):
        self._respond()

    def do_DELETE(self):
        self._respond()

    def do_OPTIONS(self):
        self.send_response(204)
        self.send_header("Access-Control-Allow-Origin", "*")
        self.send_header("Access-Control-Allow-Headers", "*")
        self.send_header("Access-Control-Allow-Methods", "GET,POST,PUT,PATCH,DELETE,OPTIONS")
        self.send_header("Content-Length", "0")
        self.end_headers()

    def log_message(self, fmt, *args):
        pass


# =============================================================================
# WebSocket echo
# =============================================================================


def recv_exact(conn, n):
    buf = bytearray()
    while len(buf) < n:
        chunk = conn.recv(n - len(buf))
        if not chunk:
            raise ConnectionError("eof")
        buf.extend(chunk)
    return bytes(buf)


def read_frame(conn):
    b0, b1 = recv_exact(conn, 2)
    fin = (b0 >> 7) & 1
    opcode = b0 & 0x0F
    masked = (b1 >> 7) & 1
    length = b1 & 0x7F
    if length == 126:
        length = struct.unpack(">H", recv_exact(conn, 2))[0]
    elif length == 127:
        length = struct.unpack(">Q", recv_exact(conn, 8))[0]
    mask = recv_exact(conn, 4) if masked else b""
    payload = bytearray(recv_exact(conn, length)) if length else bytearray()
    if masked:
        for i in range(len(payload)):
            payload[i] ^= mask[i & 3]
    return fin, opcode, bytes(payload)


def write_frame(conn, opcode, payload, fin=1):
    header = bytearray()
    header.append((0x80 if fin else 0) | (opcode & 0x0F))
    n = len(payload)
    if n < 126:
        header.append(n)
    elif n <= 0xFFFF:
        header.append(126)
        header.extend(struct.pack(">H", n))
    else:
        header.append(127)
        header.extend(struct.pack(">Q", n))
    conn.sendall(bytes(header) + payload)


def ws_handshake(conn):
    data = bytearray()
    while b"\r\n\r\n" not in data:
        chunk = conn.recv(4096)
        if not chunk:
            return False
        data.extend(chunk)
    headers = {}
    for line in data.decode("latin-1").split("\r\n")[1:]:
        if ":" in line:
            k, v = line.split(":", 1)
            headers[k.strip().lower()] = v.strip()
    key = headers.get("sec-websocket-key")
    if not key:
        return False
    accept = base64.b64encode(hashlib.sha1((key + WS_GUID).encode("ascii")).digest()).decode("ascii")
    conn.sendall(
        (
            "HTTP/1.1 101 Switching Protocols\r\n"
            "Upgrade: websocket\r\n"
            "Connection: Upgrade\r\n"
            f"Sec-WebSocket-Accept: {accept}\r\n\r\n"
        ).encode("ascii")
    )
    return True


def serve_ws_client(conn):
    try:
        if not ws_handshake(conn):
            return
        while True:
            fin, opcode, payload = read_frame(conn)
            if opcode == 0x8:  # close
                code = payload[:2] if len(payload) >= 2 else struct.pack(">H", 1000)
                write_frame(conn, 0x8, code)
                break
            if opcode == 0x9:  # ping
                write_frame(conn, 0xA, payload)
                continue
            if opcode == 0xA:  # pong
                continue
            write_frame(conn, opcode, payload, fin)
    except (ConnectionError, OSError):
        pass
    finally:
        try:
            conn.close()
        except OSError:
            pass


def ws_accept_loop(srv):
    while True:
        try:
            conn, _addr = srv.accept()
        except OSError:
            return
        threading.Thread(target=serve_ws_client, args=(conn,), daemon=True).start()


def main():
    http_port = int(sys.argv[1]) if len(sys.argv) > 1 else HTTP_PORT
    ws_port = int(sys.argv[2]) if len(sys.argv) > 2 else WS_PORT

    http_srv = http.server.ThreadingHTTPServer(("127.0.0.1", http_port), FixedHandler)
    threading.Thread(target=http_srv.serve_forever, daemon=True).start()
    print(f"[wasm-server] http listening on http://127.0.0.1:{http_port}/", flush=True)

    ws_srv = socket.socket(socket.AF_INET, socket.SOCK_STREAM)
    ws_srv.setsockopt(socket.SOL_SOCKET, socket.SO_REUSEADDR, 1)
    ws_srv.bind(("127.0.0.1", ws_port))
    ws_srv.listen(8)
    threading.Thread(target=ws_accept_loop, args=(ws_srv,), daemon=True).start()
    print(f"[wasm-server] ws echo listening on ws://127.0.0.1:{ws_port}/", flush=True)
    print("[wasm-server] ready", flush=True)

    try:
        threading.Event().wait()
    except KeyboardInterrupt:
        pass
    finally:
        ws_srv.close()
        http_srv.shutdown()


if __name__ == "__main__":
    main()
