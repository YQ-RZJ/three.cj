/**
 * @LICENSE
 * Copyright 2026 RaoZiJun
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *    http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 *
 * Runtime Library Exception to the Apache 2.0 License:
 *
 * As an exception, if you use this Software to compile your source code and
 * portions of this Software are embedded into the binary product as a result,
 * you may redistribute such product without providing attribution as would
 * otherwise be required by Sections 4(a), 4(b) and 4(d) of the License.
 *
 * @file[zh-cn] SocketUdp UDP 客户端/服务端高级封装（three.network.socket 子包）
 * @brief[zh-cn] 基于 std.net.UdpSocket 提供游戏开发友好的 UDP 通信
 * @explain[zh-cn] 提供 bind 绑定本地端口、sendTo 指定远端发送（IP + 端口 + 字节）、
 * receive 阻塞接收（返回远端地址 + 数据）、close 关闭。
 * 用法示例：
 * // 发送方
 * let udp = SocketUdp()
 * udp.bind(0)
 * udp.sendTo("127.0.0.1", 9000, "hello".toArray())
 * // 接收方
 * let udp = SocketUdp(bindPort: 9000)
 * udp.bind(9000)
 * let (from, data) = udp.receive()   // 阻塞接收
 *
 * @file[en] SocketUdp  High-level UDP client/server wrapper (three.network.socket sub-package)
 * @brief[en] A game-development-friendly UDP communication wrapper built on std.net.UdpSocket
 * @explain[en] Provides bind to bind a local port, sendTo to send to a remote peer
 * (IP + port + bytes), receive to block for data (returning remote address + data)
 * and close to shut down.
 * Usage:
 * // sender
 * let udp = SocketUdp()
 * udp.bind(0)
 * udp.sendTo("127.0.0.1", 9000, "hello".toArray())
 * // receiver
 * let udp = SocketUdp(bindPort: 9000)
 * udp.bind(9000)
 * let (from, data) = udp.receive()   // blocking receive
 */
package three.network.socket

import std.net.*
import std.core.*
import three.utils.safe.IReleasable

/**
 * @brief[zh-cn] UDP 套接字
 * @explain[zh-cn] 对 std.net.UdpSocket 的游戏开发友好封装，支持绑定端口、向指定远端发送与阻塞接收。
 *
 * @brief[en] UDP socket
 * @explain[en] A game-development-friendly wrapper around std.net.UdpSocket with port
 * binding, remote sending and blocking receive.
 *
 * @attention[zh-cn] 仅原生宿主可用（std.net.UdpSocket 收发原始 UDP）。浏览器/WASI
 * 没有原始 UDP；wasm32-wasi 下 std.net.UdpSocket 的 bind/sendTo/receiveFrom/send/receive
 * 抛 SocketException，本封装捕获后返回 false / ("", [])。浏览器侧实时通信请改用
 * SocketClient（WebSocket 宿主桥）或 WebRTC。
 * @attention[en] Native hosts only (std.net.UdpSocket sends/receives raw UDP).
 * Browsers/WASI have no raw UDP; under wasm32-wasi std.net.UdpSocket's bind/sendTo/
 * receiveFrom/send/receive throw SocketException, which this wrapper catches and turns into
 * false / ("", []). Use SocketClient (WebSocket host bridge) or WebRTC for real-time
 * traffic in the browser.
 */
public class SocketUdp <: IReleasable {
    /**
     * @brief[zh-cn] 底层 std.net 套接字
     *
     * @brief[en] Underlying std.net socket
     */
    private var _socket: Option<UdpSocket> = None

    /**
     * @brief[zh-cn] 是否已绑定
     *
     * @brief[en] Whether bound
     */
    private var _bound: Bool = false

    /**
     * @brief[zh-cn] 构造 UDP 套接字
     * @param[zh-cn] bindPort 本地绑定端口（0 = 自动分配）
     *
     * @brief[en] Constructs a UDP socket
     * @param[en] bindPort Local bind port (0 = automatically assigned)
     */
    public init(bindPort!: UInt16 = 0) {
        let s = UdpSocket(bindAt: bindPort)
        this._socket = Some(s)
    }

    /**
     * @brief[zh-cn] 是否已绑定
     * @return[zh-cn] 已绑定本地端口返回 true
     *
     * @brief[en] Whether the socket is bound
     * @return[en] Returns true when a local port is bound
     */
    public prop isBound: Bool {
        get() { this._bound }
    }

    /**
     * @brief[zh-cn] 绑定本地端口（同步）
     * @param[zh-cn] port 要绑定的端口
     * @return[zh-cn] 绑定成功返回 true；失败返回 false
     * @attention[zh-cn] wasm32-wasi 不支持原始 UDP，恒返回 false。
     *
     * @brief[en] Binds a local port (synchronous)
     * @param[en] port The port to bind
     * @return[en] Returns true on success, false on failure
     * @attention[en] Raw UDP is unsupported on wasm32-wasi; always returns false.
     */
    public func bind(port: UInt16): Bool {
        if (let Some(s) <- this._socket) {
            try {
                s.bind()
                this._bound = true
                return true
            } catch (e: Exception) {
                return false
            }
        } else {
            return false
        }
    }

    /**
     * @brief[zh-cn] 绑定（使用构造时指定的端口）
     * @return[zh-cn] 绑定成功返回 true；失败返回 false
     * @attention[zh-cn] wasm32-wasi 不支持原始 UDP，恒返回 false。
     *
     * @brief[en] Binds using the port given at construction time
     * @return[en] Returns true on success, false on failure
     * @attention[en] Raw UDP is unsupported on wasm32-wasi; always returns false.
     */
    public func bind(): Bool {
        if (let Some(s) <- this._socket) {
            try {
                s.bind()
                this._bound = true
                return true
            } catch (e: Exception) {
                return false
            }
        } else {
            return false
        }
    }

    /**
     * @brief[zh-cn] 发送数据到指定远端
     * @param[zh-cn] host 目标 IP（如 "127.0.0.1"）
     * port 目标端口
     * data 数据字节
     * @return[zh-cn] 发送成功返回 true；失败返回 false
     * @attention[zh-cn] wasm32-wasi 不支持原始 UDP，恒返回 false。
     *
     * @brief[en] Sends data to the specified remote peer
     * @param[en] host Target IP (e.g. "127.0.0.1")
     * port Target port
     * data The data bytes
     * @return[en] Returns true on success, false on failure
     * @attention[en] Raw UDP is unsupported on wasm32-wasi; always returns false.
     */
    public func sendTo(host: String, port: UInt16, data: Array<UInt8>): Bool {
        if (let Some(s) <- this._socket) {
            try {
                let addr = IPSocketAddress(host, port)
                s.sendTo(addr, data)
                return true
            } catch (e: Exception) {
                return false
            }
        } else {
            return false
        }
    }

    /**
     * @brief[zh-cn] 发送文本到指定远端（UTF-8）
     * @param[zh-cn] host 目标 IP
     * port 目标端口
     * text 待发送的文本
     * @return[zh-cn] 发送成功返回 true；失败返回 false
     * @attention[zh-cn] wasm32-wasi 不支持原始 UDP，恒返回 false。
     *
     * @brief[en] Sends a text string to the specified remote peer (UTF-8)
     * @param[en] host Target IP
     * port Target port
     * text The text to send
     * @return[en] Returns true on success, false on failure
     * @attention[en] Raw UDP is unsupported on wasm32-wasi; always returns false.
     */
    public func sendString(host: String, port: UInt16, text: String): Bool {
        return this.sendTo(host, port, text.toArray())
    }

    /**
     * @brief[zh-cn] 阻塞接收数据
     * @return[zh-cn] 返回 (远端地址字符串, 数据字节)；失败时返回 ("", [])
     * @note[zh-cn] 远端地址以 "host:port" 形式表达。
     * @attention[zh-cn] wasm32-wasi 不支持原始 UDP，恒返回 ("", [])。
     *
     * @brief[en] Receives data (blocking)
     * @return[en] Returns (remote address string, data bytes); on failure returns ("", [])
     * @note[en] The remote address is expressed as "host:port".
     * @attention[en] Raw UDP is unsupported on wasm32-wasi; always returns ("", []).
     */
    public func receive(): (String, Array<UInt8>) {
        let buf = Array<UInt8>(65536, { _ => 0u8 })
        if (let Some(s) <- this._socket) {
            try {
                let (from, n) = s.receiveFrom(buf)
                let data = Array<UInt8>(n, { _ => 0u8 })
                for (i in 0..n) {
                    data[Int64(i)] = buf[Int64(i)]
                }
                // from 是 SocketAddress（抽象），转 IPSocketAddress 取 host/port
                // （ip.address 类型不统一，统一用 toString() 表达 "host:port"）
                let host = if (let Some(ip) <- (from as IPSocketAddress)) { ip.toString() } else { from.toString() }
                return (host, data)
            } catch (e: Exception) {
                return ("", [])
            }
        } else {
            return ("", [])
        }
    }

    /**
     * @brief[zh-cn] 关闭套接字
     * @note[zh-cn] 未绑定时为幂等空操作并返回 false。
     *
     * @brief[en] Closes the socket
     * @note[en] Idempotent no-op returning false when not bound.
     */
    public func release(): Bool {
        if (let Some(s) <- this._socket) {
            try {
                s.close()
            } catch (_) {
                // 忽略关闭异常
            }
            this._socket = None
            this._bound = false
            return true
        }
        return false
    }
}
