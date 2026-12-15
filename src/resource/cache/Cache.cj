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
 * @file[zh-cn] Cache 资源缓存
 * @brief[zh-cn] 资源缓存类，为加载器提供已加载资源的全局缓存
 * @explain[zh-cn] Cache 以键值对形式缓存已加载的资源（ILoadResult），加载器首次加载后存入缓存，后续相同 URL 的请求直接返回缓存结果。提供与主流引擎一致的 Cache 语义，通过 enabled 开关控制是否启用缓存。
 *
 * @file[en] Cache  Resource caching
 * @brief[en] Resource cache class providing global caching for loaders
 * @explain[en] Cache stores loaded resources (ILoadResult) as key-value pairs. After the first load, subsequent requests for the same URL return the cached result. Provides Cache semantics consistent with mainstream engines, with an enabled toggle.
 */
package three.resource.cache

import std.collection.*
import three.core._interfaces.ILoadResult

/**
 * @brief[zh-cn] 资源缓存类，为加载器提供已加载资源的全局缓存
 * @explain[zh-cn] 以静态方式管理缓存，通过 enabled 开关控制是否启用。启用后，FileLoader/ImageLoader 等加载器会在加载成功后将结果写入缓存，并在后续加载时优先查询缓存。
 *
 * @brief[en] Resource cache class providing global caching for loaders
 * @explain[en] Manages cache statically with an enabled toggle. When enabled, loaders such as FileLoader/ImageLoader write results to cache on successful load and check cache first on subsequent loads.
 */
public class Cache {
    /**
     * @brief[zh-cn] 是否启用缓存
     * @explain[zh-cn] 默认 false（与 three.js Cache 默认关闭一致）；关闭时 add 不写入、get 直接返回 None。
     *
     * @brief[en] Whether caching is enabled
     * @explain[en] Defaults to false (same as three.js Cache); when disabled, add does not write and get returns None.
     */
    public static var enabled: Bool = false
    /**
     * @brief[zh-cn] 缓存文件字典
     *
     * @brief[en] Cached files dictionary
     */
    public static var files: HashMap<String, ILoadResult> = HashMap<String, ILoadResult>()

    /**
     * @brief[zh-cn] 向缓存中添加资源
     * @param[zh-cn] key 缓存键（通常为 URL）
     * file 加载结果
     *
     * @brief[en] Add a resource to the cache
     * @param[en] key Cache key (typically a URL)
     * file Load result
     */
    public static func add(key: String, file: ILoadResult): Unit {
        if (Cache.enabled) { Cache.files.add(key, file) }
    }

    /**
     * @brief[zh-cn] 从缓存中获取资源
     * @explain[zh-cn] 与 add 保持一致：enabled=false 时直接返回 None，不读取 files 字典。
     * @param[zh-cn] key 缓存键
     * @return[zh-cn] 缓存的加载结果，不存在或未启用时返回 None
     *
     * @brief[en] Get a resource from the cache
     * @explain[en] Consistent with add: when enabled=false returns None without reading the files map.
     * @param[en] key Cache key
     * @return[en] Cached load result, or None if not found or caching is disabled
     */
    public static func get(key: String): Option<ILoadResult> {
        if (!Cache.enabled) { return None }
        return Cache.files.get(key)
    }

    /**
     * @brief[zh-cn] 从缓存中移除资源
     * @param[zh-cn] key 缓存键
     *
     * @brief[en] Remove a resource from the cache
     * @param[en] key Cache key
     */
    public static func remove(key: String): Unit {
        Cache.files.remove(key)
    }

    /**
     * @brief[zh-cn] 清空所有缓存
     *
     * @brief[en] Clear all cached resources
     */
    public static func clear(): Unit {
        Cache.files.clear()
    }
}
