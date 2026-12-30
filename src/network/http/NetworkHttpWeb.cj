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
 * @file[zh-cn] NetworkHttpWeb HTTP 客户端 wasm 后端（three.network.http 子包）
 * @brief[zh-cn] wasm32-wasi 下用浏览器 fetch 桥替代 httpclient4cj
 * @explain[zh-cn] 公开面与 NetworkHttp.cj 完全一致（HttpClient 的同名类、同样的
 * execute/enqueue/release 签名），调用方代码无需改动。
 *
 * ## 为什么要换后端
 * httpclient4cj 依赖 OpenSSL + 原生 socket，而 wasm32-wasi 既没有 socket 也没有
 * TLS 栈；cjc 的 wasm 后端在编译 httpclient4cj.net 包时直接报
 * "unsupported WASI root publication"，即该包在 wasm 下不可编译。
 * 浏览器侧的 HTTP 由宿主 fetch 承担（TLS/证书/CORS/连接池/HTTP2 全部交给浏览器）。
 *
 * ## 桥接契约（wasi 宿主必须提供这两个 import）
 * - `three_web_http_request(url, method, headersText, body, bodyLen, timeoutMs, out)`
 *   同步返回：宿主在内部完成 `await fetch(...)` 后才返回（wasm 侧看到的是阻塞调用）。
 *   返回 0 表示请求已完成（含 4xx/5xx，状态码在 out.status），非 0 表示网络层错误。
 * - `three_web_free(ptr)`：释放宿主用 `_malloc` 分配的 headers/body 缓冲。
 *
 * `headersText` 采用 `name\tvalue\n` 逐行格式（比 JSON 少一层解析，双方都简单）；
 * 响应头同理。正文按原始字节传递，二进制响应不丢字节。
 *
 * ## 能力丢失（相对原生实现）
 * @attention[wasm] 以下能力在 wasm 下不再由引擎掌控，改为浏览器默认行为：
 *   - 连接/读取/写入超时只保留"整体超时"语义（timeoutMs），不再区分阶段；
 *   - 连接池、缓存、CookieJar、代理、HTTP/2 协商由浏览器决定，引擎无法配置；
 *   - 响应头受 CORS 限制（跨域时只暴露简单响应头，除非服务端配置
 *     Access-Control-Expose-Headers）；
 *   - 证书校验、重定向策略由浏览器负责，无法自定义。
 * @attention[wasm] `enqueue` 在 wasm 下是"同步执行 + 立即回调"：wasi 宿主没有
 *   事件循环可挂起，无法提供真正的异步回调；语义上仍然保证成功/失败回调被调用一次。
 *
 * @file[en] NetworkHttpWeb HTTP client wasm backend (three.network.http sub-package)
 * @brief[en] Replaces httpclient4cj with a browser fetch bridge under wasm32-wasi
 * @explain[en] Public surface is identical to NetworkHttp.cj (same HttpClient class,
 * same execute/enqueue/release signatures), so call sites need no changes.
 */

package three.network.http

import std.collection.*
import three.utils.safe.IReleasable
// 桥接声明收敛在 _vendor/webnet/WebNet.cj（P8：业务包不出现 foreign func）
@When[os == "WASI"]
import three._vendor.webnet.WebHttpResult
@When[os == "WASI"]
import three._vendor.webnet.web_http_request_cj
@When[os == "WASI"]
import three._vendor.webnet.web_free_cj

// =============================================================================
// HttpClient：wasm 实现（与 NetworkHttp.cj 中的原生实现同名同签名）
// =============================================================================

/**
 * @brief[zh-cn] 可配置 HTTP 客户端（wasm 后端）
 * @explain[zh-cn] 与原生实现保持相同的构造参数与公开方法，内部改走浏览器 fetch 桥。
 *
 * @brief[en] Configurable HTTP client (wasm backend)
 * @explain[en] Keeps the same constructor parameters and public methods as the native
 * implementation; internally uses the browser fetch bridge.
 */
@When[os == "WASI"]
public class HttpClient <: IReleasable {
    /**
     * @brief[zh-cn] 连接超时（毫秒）—— wasm 下并入整体超时
     *
     * @brief[en] Connect timeout in milliseconds — merged into the overall timeout on wasm
     */
    public let connectTimeoutMs: Int64

    /**
     * @brief[zh-cn] 读取超时（毫秒）—— wasm 下并入整体超时
     *
     * @brief[en] Read timeout in milliseconds — merged into the overall timeout on wasm
     */
    public let readTimeoutMs: Int64

    /**
     * @brief[zh-cn] 写入超时（毫秒）—— wasm 下并入整体超时
     *
     * @brief[en] Write timeout in milliseconds — merged into the overall timeout on wasm
     */
    public let writeTimeoutMs: Int64

    /**
     * @brief[zh-cn] 构造客户端
     * @param[zh-cn] connectTimeoutMs 连接超时（毫秒，默认 10000）
     * readTimeoutMs 读取超时（毫秒，默认 10000）
     * writeTimeoutMs 写入超时（毫秒，默认 10000）
     *
     * @brief[en] Constructs a client
     * @param[en] connectTimeoutMs Connect timeout in milliseconds (default 10000)
     * readTimeoutMs Read timeout in milliseconds (default 10000)
     * writeTimeoutMs Write timeout in milliseconds (default 10000)
     */
    public init(connectTimeoutMs!: Int64 = 10000,
                readTimeoutMs!: Int64 = 10000,
                writeTimeoutMs!: Int64 = 10000) {
        this.connectTimeoutMs = connectTimeoutMs
        this.readTimeoutMs = readTimeoutMs
        this.writeTimeoutMs = writeTimeoutMs
    }

    /**
     * @brief[zh-cn] 执行请求（同步，语义与原生一致：返回即拿到完整响应）
     * @param[zh-cn] req 请求描述
     * @return[zh-cn] 返回 HTTP 响应（4xx/5xx 也正常返回，不抛异常）
     * @note[zh-cn] 网络层失败（超时/CORS/中止/连接失败）抛出异常，与原生
     *              `call.execute()` 的失败语义一致（R4 方案 B）。
     * @attention[wasm] 连接/读取/写入超时合并为一个整体超时（取三者最大值）。
     *
     * @brief[en] Executes a request synchronously (same semantics as native: returns the full response)
     * @param[en] req Request description
     * @return[en] The HTTP response (4xx/5xx are returned normally, not thrown)
     * @note[en] Network-layer failures (timeout/CORS/abort/connection failure) throw an exception,
     *              matching the native `call.execute()` failure semantics (R4 option B).
     * @attention[wasm] Connect/read/write timeouts are merged into one overall timeout (max of the three).
     */
    public func execute(req: HttpRequest): HttpResponse {
        // 原生实现区分连接/读取/写入超时，wasm 下 fetch 只有一个整体超时，取三者最大值
        var timeout = this.connectTimeoutMs
        if (this.readTimeoutMs > timeout) {
            timeout = this.readTimeoutMs
        }
        if (this.writeTimeoutMs > timeout) {
            timeout = this.writeTimeoutMs
        }
        let headersText = HttpClient.joinHeaders(req.headers)
        var bodyBytes = Array<UInt8>()
        if (let Some(s) <- req.body) {
            bodyBytes = s.toArray()
        }

        let outArr = Array<WebHttpResult>(1, { _ => WebHttpResult() })
        let cUrl = unsafe { LibC.mallocCString(req.url) }
        let cMethod = unsafe { LibC.mallocCString(req.method) }
        let cHeaders = unsafe { LibC.mallocCString(headersText) }
        let bodyHandle = unsafe { acquireArrayRawData(bodyBytes) }
        let outHandle = unsafe { acquireArrayRawData(outArr) }
        let rc = unsafe {
            web_http_request_cj(cUrl, cMethod, cHeaders, bodyHandle.pointer,
                bodyBytes.size, timeout, outHandle.pointer)
        }
        unsafe {
            releaseArrayRawData(outHandle)
            releaseArrayRawData(bodyHandle)
            LibC.free(cUrl)
            LibC.free(cMethod)
            LibC.free(cHeaders)
        }
        let out = outArr[0]
        // 宿主无论成功失败都可能填写了缓冲，统一在拷贝后释放
        let respHeaders = HttpClient.parseHeaders(out)
        let respBody = HttpClient.copyBytes(out.bodyPtr, out.bodyLen)
        unsafe {
            if (!out.headersPtr.isNull()) {
                web_free_cj(out.headersPtr)
            }
            if (!out.bodyPtr.isNull()) {
                web_free_cj(out.bodyPtr)
            }
        }
        if (rc != 0 || out.error != 0) {
            // 与原生 `call.execute()` 对齐（R4 方案 B）：网络层失败抛出异常
            throw Exception("HttpClient.execute failed: wasm fetch error ${out.error} (status ${out.status})")
        }
        var body: Option<String> = None
        if (let Some(raw) <- respBody) {
            try {
                body = Some(String.fromUtf8(raw))
            } catch (e: Exception) {
                body = None
            }
        }
        return HttpResponse(Int64(out.status), "OK", headers: respHeaders, body: body,
            bodyBytes: respBody)
    }

    /**
     * @brief[zh-cn] 执行请求（异步回调）
     * @param[zh-cn] req 请求描述
     * onSuccess 成功回调：(HttpResponse) -> Unit
     * onFailure 失败回调：(String) -> Unit
     * @attention[wasm] wasi 宿主无事件循环，这里同步执行后立即回调；
     * 保证成功/失败回调恰好被调用一次（execute 抛出的网络错误转交 onFailure）。
     *
     * @brief[en] Executes a request asynchronously via callbacks
     * @param[en] req Request description
     * onSuccess Success callback: (HttpResponse) -> Unit
     * onFailure Failure callback: (String) -> Unit
     * @attention[wasm] The WASI host has no event loop, so this runs synchronously and invokes the
     * callback before returning; success or failure callback is guaranteed to run exactly once
     * (network errors thrown by execute are forwarded to onFailure).
     */
    public func enqueue(req: HttpRequest,
                        onSuccess: (HttpResponse) -> Unit,
                        onFailure: (String) -> Unit): Unit {
        try {
            onSuccess(this.execute(req))
        } catch (e: Exception) {
            onFailure(e.toString())
        }
    }

    /**
     * @brief[zh-cn] 释放资源（无连接池，幂等空操作）
     *
     * @brief[en] Releases resources (no connection pool; idempotent no-op)
     */
    public func release(): Bool {
        return true
    }

    /**
     * @brief[zh-cn] 把 (name, value) 数组拼成 name\tvalue\n 文本
     */
    private static func joinHeaders(headers: Array<(String, String)>): String {
        let sb = StringBuilder()
        for ((name, value) in headers) {
            sb.append(name)
            sb.append("\t")
            sb.append(value)
            sb.append("\n")
        }
        return sb.toString()
    }

    /**
     * @brief[zh-cn] 解析 name\tvalue\n 文本为 (name, value) 数组
     */
    private static func parseHeaders(out: WebHttpResult): Array<(String, String)> {
        let list = ArrayList<(String, String)>()
        if (out.headersPtr.isNull() || out.headersLen <= 0) {
            return Array<(String, String)>(0, { _ => ("", "") })
        }
        let text = String.fromUtf8(HttpClient.readBytes(out.headersPtr, out.headersLen))
        for (line in text.split("\n")) {
            if (line.size == 0) {
                continue
            }
            if (let Some(pos) <- line.indexOf("\t")) {
                list.add((line[0..pos], line[pos + 1..line.size]))
            } else {
                list.add((line, ""))
            }
        }
        let arr = Array<(String, String)>(list.size, { _ => ("", "") })
        for (i in 0..list.size) {
            arr[i] = list[i]
        }
        return arr
    }

    /**
     * @brief[zh-cn] 从宿主缓冲拷贝字节
     */
    private static func copyBytes(ptr: CPointer<UInt8>, len: Int64): Option<Array<UInt8>> {
        if (ptr.isNull() || len <= 0) {
            return None
        }
        return Some(HttpClient.readBytes(ptr, len))
    }

    /**
     * @brief[zh-cn] 读取 C 缓冲为仓颉字节数组
     */
    private static func readBytes(ptr: CPointer<UInt8>, len: Int64): Array<UInt8> {
        return unsafe { Array<UInt8>(len, { i => (ptr + i).read() }) }
    }
}
