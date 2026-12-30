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
 * @file[zh-cn] ResourceRead 资源字节读取（跨平台）
 * @brief[zh-cn] 统一 loader 的资源字节读取入口：桌面端读本地文件；WASI 端先尝试文件系统，失败后经 HTTP 桥按页面相对路径拉取
 * @explain[zh-cn] 浏览器 WASI 没有可用的本地文件系统，资源随页面以静态文件形式提供。
 * readResourceBytes 在 WASI 下对相对路径先尝试 File.readFrom（Node WASI preopen 可用），
 * 抛异常时回退到 three.network.http（浏览器侧由宿主同步 XHR 实现），
 * 因而测试页可直接通过相对 URL（如 "res/model.glb"）加载资源，与桌面端调用方零改动。
 *
 * @file[en] ResourceRead  Cross-platform resource byte reading
 * @brief[en] Unified resource byte reader for loaders: local file on desktop; on WASI tries the
 * filesystem first, then falls back to the HTTP bridge using the page-relative URL
 * @explain[en] Browser WASI has no local filesystem; resources are served as static files next to
 * the page. On WASI, readResourceBytes first tries File.readFrom (usable with Node WASI preopens)
 * and falls back to three.network.http (implemented by sync XHR on the browser host) when it
 * throws, so test pages can load assets via relative URLs (e.g. "res/model.glb") unchanged.
 *
 * @package three.resource.loader
 */
package three.resource.loader

import std.fs.*
import three.network.http.*

/**
 * @brief[zh-cn] 读取资源文件字节（native：直接读本地文件）
 * @param[zh-cn] path 资源路径
 * @return[zh-cn] 文件字节内容
 *
 * @brief[en] Reads resource file bytes (native: reads the local file directly)
 * @param[en] path Resource path
 * @return[en] File bytes
 */
@When[os != "WASI"]
public func readResourceBytes(path: String): Array<UInt8> {
    return File.readFrom(path)
}

/**
 * @brief[zh-cn] 读取资源文件字节（WASI：先试文件系统，失败回退 HTTP 桥）
 * @param[zh-cn] path 资源路径（可为页面相对路径或 http(s) URL）
 * @return[zh-cn] 资源字节内容
 * @note[zh-cn] 浏览器无本地文件系统，相对路径经 `NetworkHttp`（宿主同步 fetch/XHR 桥）拉取；
 *              Node WASI 提供 preopen 时仍优先读文件系统。
 *
 * @brief[en] Reads resource file bytes (WASI: tries the filesystem first, then falls back to the HTTP bridge)
 * @param[en] path Resource path (page-relative path or an http(s) URL)
 * @return[en] Resource bytes
 * @note[en] Browsers have no local filesystem, so relative paths are fetched through
 *              `NetworkHttp` (host synchronous fetch/XHR bridge); Node WASI with preopens still reads the filesystem first.
 */
@When[os == "WASI"]
public func readResourceBytes(path: String): Array<UInt8> {
    if (path.startsWith("http://") || path.startsWith("https://")) {
        return _readResourceHttp(path)
    }
    try {
        return File.readFrom(path)
    } catch (_: Exception) {
        return _readResourceHttp(path)
    }
}

@When[os == "WASI"]
private func _readResourceHttp(url: String): Array<UInt8> {
    let resp = NetworkHttp.execute(HttpRequest.get(url))
    if (!resp.isSuccess) {
        throw Exception("readResourceBytes: HTTP ${resp.code} for ${url}")
    }
    match (resp.bodyBytes) {
        case Some(bytes) => return bytes
        case None => throw Exception("readResourceBytes: empty body for ${url}")
    }
}
