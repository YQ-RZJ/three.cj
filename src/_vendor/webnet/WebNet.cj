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
 * @file[zh-cn] webnet Web 网络桥（wasm32-wasi 专用）
 * @brief[zh-cn] 承载宿主 fetch / WebSocket 桥（three.cj-cxx/webnet/webnet.js）的 foreign 声明与包装
 * @explain[zh-cn] wasm32-wasi 下没有可用的原生 socket（httpclient4cj / std.net.TcpSocket 不可用），
 *                HTTP 与 WebSocket 改由宿主 JS 提供。本文件集中放置这些桥接声明
 *                （foreign func 仅允许在 src/_vendor/），并对外提供 *_cj 包装，
 *                three.network.http / three.network.socket / three.network.transport 的 WASI
 *                实现只调用包装函数。
 *
 * @file[en] webnet Web network bridge (wasm32-wasi only)
 * @brief[en] Holds the foreign declarations and wrappers for the host fetch / WebSocket bridge (three.cj-cxx/webnet/webnet.js)
 * @explain[en] wasm32-wasi has no usable native sockets (httpclient4cj / std.net.TcpSocket are unavailable),
 *                so HTTP and WebSocket are provided by host JS. This file keeps the bridge declarations
 *                (foreign func is only allowed under src/_vendor/) and exposes *_cj wrappers;
 *                the WASI implementations under three.network.http / three.network.socket /
 *                three.network.transport only call these wrappers.
 *
 * @package three._vendor.webnet
 */
protected package three._vendor.webnet

// =============================================================================
// HTTP 桥（ABI 与 three.cj-cxx/webnet/webnet.js 对齐）
// =============================================================================

/**
 * @brief[zh-cn] fetch 桥的响应结果（C ABI 布局，与 webnet.js 写入的字段顺序一致）
 * @explain[zh-cn] headersText / body 缓冲由宿主分配，引擎拷贝后必须调用 web_free_cj 释放。
 *
 * @brief[en] Response struct of the fetch bridge (C ABI layout, field order matches webnet.js)
 * @explain[en] headersText / body buffers are allocated by the host; the engine must call web_free_cj after copying.
 */
@When[os == "WASI"]
@C
public struct WebHttpResult {
    /**
     * @brief[zh-cn] HTTP 状态码（0 表示未拿到响应）
     *
     * @brief[en] HTTP status code (0 when no response was received)
     */
    public var status: Int32 = 0
    /**
     * @brief[zh-cn] 错误码：0=成功，非 0=网络错误/超时/CORS/中止
     *
     * @brief[en] Error code: 0=ok, non-zero=network error/timeout/CORS/abort
     */
    public var error: Int32 = 0
    /**
     * @brief[zh-cn] 响应头文本（name\tvalue\n 逐行）
     *
     * @brief[en] Response headers text (one "name\tvalue" per line)
     */
    public var headersPtr: CPointer<UInt8> = CPointer<UInt8>()
    /**
     * @brief[zh-cn] 响应头文本字节数
     *
     * @brief[en] Response headers text length in bytes
     */
    public var headersLen: Int64 = 0
    /**
     * @brief[zh-cn] 响应正文
     *
     * @brief[en] Response body pointer
     */
    public var bodyPtr: CPointer<UInt8> = CPointer<UInt8>()
    /**
     * @brief[zh-cn] 响应正文字节数
     *
     * @brief[en] Response body length in bytes
     */
    public var bodyLen: Int64 = 0

    public init() {}
}

/**
 * @brief[zh-cn] 执行一次 HTTP 请求（宿主 fetch 桥，同步返回）
 * @attention[wasm] 该符号由 wasi 宿主以 import 形式提供；wasm 产物链接时需要
 * `--allow-undefined`（或宿主显式实现该 import），否则会报 undefined symbol。
 * @param[zh-cn] url 请求 URL
 * @param[zh-cn] method HTTP 方法
 * @param[zh-cn] headersText 请求头文本（name\tvalue\n 逐行）
 * @param[zh-cn] body 请求正文指针（可为空）
 * @param[zh-cn] bodyLen 请求正文字节数
 * @param[zh-cn] timeoutMs 整体超时（毫秒）
 * @param[zh-cn] out 响应结果输出指针
 * @return[zh-cn] 0=请求已完成（含 4xx/5xx），非 0=网络层错误
 *
 * @brief[en] Performs one HTTP request via the host fetch bridge (synchronous)
 * @param[en] url Request URL
 * @param[en] method HTTP method
 * @param[en] headersText Request headers text (one "name\tvalue" per line)
 * @param[en] body Request body pointer (may be empty)
 * @param[en] bodyLen Request body length in bytes
 * @param[en] timeoutMs Overall timeout in milliseconds
 * @param[en] out Response result output pointer
 * @return[en] 0 when the request completed (including 4xx/5xx), non-zero on network error
 */
@When[os == "WASI"]
foreign func three_web_http_request(url: CString,
                                    method: CString,
                                    headersText: CString,
                                    body: CPointer<UInt8>,
                                    bodyLen: Int64,
                                    timeoutMs: Int64,
                                    out: CPointer<WebHttpResult>): Int32

/**
 * @brief[zh-cn] 释放宿主分配的缓冲
 * @attention[wasm] 同 three_web_http_request，由宿主提供。
 * @param[zh-cn] ptr 宿主分配的缓冲指针
 *
 * @brief[en] Frees a host-allocated buffer
 * @param[en] ptr Host-allocated buffer pointer
 */
@When[os == "WASI"]
foreign func three_web_free(ptr: CPointer<UInt8>): Unit

/**
 * @brief[zh-cn] 执行一次 HTTP 请求（调用 foreign 桥）
 * @param[zh-cn] url 请求 URL
 * @param[zh-cn] method HTTP 方法
 * @param[zh-cn] headersText 请求头文本（name\tvalue\n 逐行）
 * @param[zh-cn] body 请求正文指针（可为空）
 * @param[zh-cn] bodyLen 请求正文字节数
 * @param[zh-cn] timeoutMs 整体超时（毫秒）
 * @param[zh-cn] out 响应结果输出指针
 * @return[zh-cn] 0=请求已完成，非 0=网络层错误
 *
 * @brief[en] Performs one HTTP request (calls the foreign bridge)
 * @param[en] url Request URL
 * @param[en] method HTTP method
 * @param[en] headersText Request headers text (one "name\tvalue" per line)
 * @param[en] body Request body pointer (may be empty)
 * @param[en] bodyLen Request body length in bytes
 * @param[en] timeoutMs Overall timeout in milliseconds
 * @param[en] out Response result output pointer
 * @return[en] 0 when the request completed, non-zero on network error
 */
@When[os == "WASI"]
public func web_http_request_cj(url: CString,
                                method: CString,
                                headersText: CString,
                                body: CPointer<UInt8>,
                                bodyLen: Int64,
                                timeoutMs: Int64,
                                out: CPointer<WebHttpResult>): Int32 {
    return unsafe {
        three_web_http_request(url, method, headersText, body, bodyLen, timeoutMs, out)
    }
}

/**
 * @brief[zh-cn] 释放宿主分配的缓冲（调用 foreign 桥）
 * @param[zh-cn] ptr 宿主分配的缓冲指针
 *
 * @brief[en] Frees a host-allocated buffer (calls the foreign bridge)
 * @param[en] ptr Host-allocated buffer pointer
 */
@When[os == "WASI"]
public func web_free_cj(ptr: CPointer<UInt8>): Unit {
    unsafe {
        three_web_free(ptr)
    }
}

// =============================================================================
// WebSocket 桥（ABI 与 webnet.js 对齐）
// =============================================================================

/**
 * @brief[zh-cn] 打开 WebSocket 连接（句柄 >0 表示成功，0/负值为失败）
 * @param[zh-cn] url WebSocket URL（ws:// 或 wss://）
 * @param[zh-cn] protocols 子协议列表（可为空串）
 * @return[zh-cn] 连接句柄
 *
 * @brief[en] Opens a WebSocket connection (handle >0 on success, 0/negative on failure)
 * @param[en] url WebSocket URL (ws:// or wss://)
 * @param[en] protocols Sub-protocol list (may be an empty string)
 * @return[en] Connection handle
 */
@When[os == "WASI"]
foreign func three_web_ws_open(url: CString, protocols: CString): Int32

/**
 * @brief[zh-cn] 关闭 WebSocket 连接
 * @param[zh-cn] handle 连接句柄
 * @param[zh-cn] code 关闭状态码
 * @param[zh-cn] reason 关闭原因
 *
 * @brief[en] Closes a WebSocket connection
 * @param[en] handle Connection handle
 * @param[en] code Close status code
 * @param[en] reason Close reason
 */
@When[os == "WASI"]
foreign func three_web_ws_close(handle: Int32, code: Int32, reason: CString): Unit

/**
 * @brief[zh-cn] 释放连接句柄（不发送关闭帧）
 * @param[zh-cn] handle 连接句柄
 *
 * @brief[en] Disposes a connection handle (without sending a close frame)
 * @param[en] handle Connection handle
 */
@When[os == "WASI"]
foreign func three_web_ws_dispose(handle: Int32): Unit

/**
 * @brief[zh-cn] 查询连接状态
 * @param[zh-cn] handle 连接句柄
 * @return[zh-cn] 状态码（与 webnet.js 约定一致）
 *
 * @brief[en] Queries the connection state
 * @param[en] handle Connection handle
 * @return[en] State code (matching webnet.js)
 */
@When[os == "WASI"]
foreign func three_web_ws_state(handle: Int32): Int32

/**
 * @brief[zh-cn] 发送一条消息
 * @param[zh-cn] handle 连接句柄
 * @param[zh-cn] data 数据指针
 * @param[zh-cn] len 数据字节数
 * @param[zh-cn] isBinary 1=二进制帧，0=文本帧
 * @return[zh-cn] 0=成功，非 0=失败
 *
 * @brief[en] Sends one message
 * @param[en] handle Connection handle
 * @param[en] data Data pointer
 * @param[en] len Data length in bytes
 * @param[en] isBinary 1=binary frame, 0=text frame
 * @return[en] 0 on success, non-zero on failure
 */
@When[os == "WASI"]
foreign func three_web_ws_send(handle: Int32, data: CPointer<UInt8>, len: Int32, isBinary: Int32): Int32

/**
 * @brief[zh-cn] 非阻塞接收一条消息
 * @param[zh-cn] handle 连接句柄
 * @param[zh-cn] buf 目标缓冲
 * @param[zh-cn] cap 目标缓冲容量（字节）
 * @return[zh-cn] 收到字节数；0=暂无数据；-1=已关闭/失败
 *
 * @brief[en] Receives one message without blocking
 * @param[en] handle Connection handle
 * @param[en] buf Destination buffer
 * @param[en] cap Destination buffer capacity in bytes
 * @return[en] Bytes received; 0=no data yet; -1=closed/failed
 */
@When[os == "WASI"]
foreign func three_web_ws_recv(handle: Int32, buf: CPointer<UInt8>, cap: Int32): Int32

/**
 * @brief[zh-cn] 读取最近一次错误文本
 * @param[zh-cn] handle 连接句柄
 * @param[zh-cn] buf 目标缓冲（NUL 结尾）
 * @param[zh-cn] cap 目标缓冲容量（字节）
 * @return[zh-cn] 写入的错误文本字节数（0 表示无错误）
 *
 * @brief[en] Reads the latest error text
 * @param[en] handle Connection handle
 * @param[en] buf Destination buffer (NUL-terminated)
 * @param[en] cap Destination buffer capacity in bytes
 * @return[en] Length of the error text written (0 when there is no error)
 */
@When[os == "WASI"]
foreign func three_web_ws_error(handle: Int32, buf: CPointer<UInt8>, cap: Int32): Int32

/**
 * @brief[zh-cn] 打开 WebSocket 连接（调用 foreign 桥）
 * @param[zh-cn] url WebSocket URL（ws:// 或 wss://）
 * @param[zh-cn] protocols 子协议列表（可为空串）
 * @return[zh-cn] 连接句柄
 *
 * @brief[en] Opens a WebSocket connection (calls the foreign bridge)
 * @param[en] url WebSocket URL (ws:// or wss://)
 * @param[en] protocols Sub-protocol list (may be an empty string)
 * @return[en] Connection handle
 */
@When[os == "WASI"]
public func web_ws_open_cj(url: CString, protocols: CString): Int32 {
    return unsafe {
        three_web_ws_open(url, protocols)
    }
}

/**
 * @brief[zh-cn] 关闭 WebSocket 连接（调用 foreign 桥）
 * @param[zh-cn] handle 连接句柄
 * @param[zh-cn] code 关闭状态码
 * @param[zh-cn] reason 关闭原因
 *
 * @brief[en] Closes a WebSocket connection (calls the foreign bridge)
 * @param[en] handle Connection handle
 * @param[en] code Close status code
 * @param[en] reason Close reason
 */
@When[os == "WASI"]
public func web_ws_close_cj(handle: Int32, code: Int32, reason: CString): Unit {
    unsafe {
        three_web_ws_close(handle, code, reason)
    }
}

/**
 * @brief[zh-cn] 释放连接句柄（调用 foreign 桥）
 * @param[zh-cn] handle 连接句柄
 *
 * @brief[en] Disposes a connection handle (calls the foreign bridge)
 * @param[en] handle Connection handle
 */
@When[os == "WASI"]
public func web_ws_dispose_cj(handle: Int32): Unit {
    unsafe {
        three_web_ws_dispose(handle)
    }
}

/**
 * @brief[zh-cn] 查询连接状态（调用 foreign 桥）
 * @param[zh-cn] handle 连接句柄
 * @return[zh-cn] 状态码
 *
 * @brief[en] Queries the connection state (calls the foreign bridge)
 * @param[en] handle Connection handle
 * @return[en] State code
 */
@When[os == "WASI"]
public func web_ws_state_cj(handle: Int32): Int32 {
    return unsafe {
        three_web_ws_state(handle)
    }
}

/**
 * @brief[zh-cn] 发送一条消息（调用 foreign 桥）
 * @param[zh-cn] handle 连接句柄
 * @param[zh-cn] data 数据指针
 * @param[zh-cn] len 数据字节数
 * @param[zh-cn] isBinary 1=二进制帧，0=文本帧
 * @return[zh-cn] 0=成功，非 0=失败
 *
 * @brief[en] Sends one message (calls the foreign bridge)
 * @param[en] handle Connection handle
 * @param[en] data Data pointer
 * @param[en] len Data length in bytes
 * @param[en] isBinary 1=binary frame, 0=text frame
 * @return[en] 0 on success, non-zero on failure
 */
@When[os == "WASI"]
public func web_ws_send_cj(handle: Int32, data: CPointer<UInt8>, len: Int32, isBinary: Int32): Int32 {
    return unsafe {
        three_web_ws_send(handle, data, len, isBinary)
    }
}

/**
 * @brief[zh-cn] 非阻塞接收一条消息（调用 foreign 桥）
 * @param[zh-cn] handle 连接句柄
 * @param[zh-cn] buf 目标缓冲
 * @param[zh-cn] cap 目标缓冲容量（字节）
 * @return[zh-cn] 收到字节数；0=暂无数据；-1=已关闭/失败
 *
 * @brief[en] Receives one message without blocking (calls the foreign bridge)
 * @param[en] handle Connection handle
 * @param[en] buf Destination buffer
 * @param[en] cap Destination buffer capacity in bytes
 * @return[en] Bytes received; 0=no data yet; -1=closed/failed
 */
@When[os == "WASI"]
public func web_ws_recv_cj(handle: Int32, buf: CPointer<UInt8>, cap: Int32): Int32 {
    return unsafe {
        three_web_ws_recv(handle, buf, cap)
    }
}

/**
 * @brief[zh-cn] 读取最近一次错误文本（调用 foreign 桥）
 * @param[zh-cn] handle 连接句柄
 * @param[zh-cn] buf 目标缓冲（NUL 结尾）
 * @param[zh-cn] cap 目标缓冲容量（字节）
 * @return[zh-cn] 写入的错误文本字节数（0 表示无错误）
 *
 * @brief[en] Reads the latest error text (calls the foreign bridge)
 * @param[en] handle Connection handle
 * @param[en] buf Destination buffer (NUL-terminated)
 * @param[en] cap Destination buffer capacity in bytes
 * @return[en] Length of the error text written (0 when there is no error)
 */
@When[os == "WASI"]
public func web_ws_error_cj(handle: Int32, buf: CPointer<UInt8>, cap: Int32): Int32 {
    return unsafe {
        three_web_ws_error(handle, buf, cap)
    }
}
