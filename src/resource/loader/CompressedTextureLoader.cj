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
 * @file[zh-cn] CompressedTextureLoader 压缩纹理加载器
 * @brief[zh-cn] 加载 S3TC/ASTC/ETC 等压缩纹理
 * @explain[zh-cn] 压缩纹理加载器抽象基类，子类需实现 parse() 方法解析具体格式（如 DDS/KTX/PVR）。
 *
 * @file[en] CompressedTextureLoader  Compressed texture loader
 * @brief[en] Loads S3TC/ASTC/ETC compressed textures
 * @explain[en] Abstract base class for compressed texture loaders. Subclasses must implement parse() for specific formats (e.g., DDS/KTX/PVR).
 */
package three.resource.loader

import three.core._interfaces.ILoadResult
import three.utils.constants.*
import three.renderers.textures.*
import std.collection.*
import std.fs.*
import std.io.*

/**
 * @brief[zh-cn] 压缩纹理加载器抽象基类，用于加载 S3TC、ASTC、ETC 等压缩纹理格式
 * @explain[zh-cn] 子类需实现 parse() 方法解析具体格式。
 *
 * @brief[en] Abstract base class for compressed texture loaders, for loading S3TC, ASTC, ETC compressed texture formats
 * @explain[en] Subclasses must implement parse() to parse specific formats.
 *
 * @extends Loader
 */
public open class CompressedTextureLoader <: Loader {
    public init(manager: LoadingManager) {
        super(manager: manager)
    }

    public init() {
        super()
    }

    /**
     * @param[zh-cn] url 纹理文件路径
     * @param[zh-cn] onLoad 加载完成回调
     * @param[zh-cn] onProgress 进度回调
     * @param[zh-cn] onError 错误回调
     *
     * @param[en] url Texture file path
     * @param[en] onLoad Load complete callback
     * @param[en] onProgress Progress callback
     * @param[en] onError Error callback
     *
     * 开始加载压缩纹理
     * 使用 std.fs.File.readFrom 读取压缩纹理文件，调用 parse 解析，
     * 并将解析结果（width/height/format/mipmaps 等）应用到 CompressedTexture。
     */
    public override func load(url: String, onLoad: (ILoadResult) -> Unit, onProgress: (Int64) -> Unit, onError: (String) -> Unit): Unit {
        try {
            this.manager.itemStart(url)
            onProgress(0)

            let fullPath = if (this.path != "") { this.path + "/" + url } else { url }
            let filePath = Path(fullPath)
            let bytes = File.readFrom(filePath)
            let total = bytes.size
            onProgress(total)

            // 面数由文件容器元数据决定（bimg 的 cubeMap 标志），不再固定按 cubemap 解析；
            // 2D DDS/KTX/PVR 只提取 1 个面的 mip 链。
            let texData = this.parse(bytes, false)
            if (texData.size == 0) {
                throw Exception("CompressedTextureLoader: parse failed for " + url)
            }

            // texture.image = images; texture.format = texDatas.format; texture.needsUpdate = true;
            let width = _texDataInt(texData, "width", 0)
            let height = _texDataInt(texData, "height", 0)
            if (width <= 0 || height <= 0) {
                throw Exception("CompressedTextureLoader: invalid texture size ${width}x${height} for " + url)
            }
            let format = _texDataInt(texData, "format", RGBAFormat)
            let compressedTexture = CompressedTexture(Array<UInt8>(), width, height, format: format)

            
            if (let Some(v) <- texData.get("mipmapCount")) {
                match (v) {
                    case i: Int64 => if (i == 1) { compressedTexture.minFilter = LinearFilter }
                    case f: Float64 => if (Int64(f) == 1) { compressedTexture.minFilter = LinearFilter }
                    case _ => ()
                }
            }

            
            if (let Some(v) <- texData.get("mipmaps")) {
                match (v) {
                    case list: ArrayList<Any> =>
                        compressedTexture.mipmaps = list
                        // 只有 1 层 mip 时不能使用 mipmap 过滤
                        if (list.size <= 1) { compressedTexture.minFilter = LinearFilter }
                    case _ => ()
                }
            }

            compressedTexture.needsUpdate = true

            this.manager.itemEnd(url)
            onLoad(compressedTexture)
        } catch (e: Exception) {
            this.manager.itemError(url)
            onError(e.toString())
        }
    }

    /**
     * @brief[zh-cn] 从内存原始字节解析压缩纹理（DDS/KTX/PVR 等），返回 CompressedTexture
     * @param[zh-cn] buffer 原始二进制数据
     * @return[zh-cn] 解析得到的 CompressedTexture（可挂材质 map）；解析失败抛出异常
     *
     * @brief[en] Parse a compressed texture (DDS/KTX/PVR) from raw bytes into a CompressedTexture
     * @param[en] buffer Raw binary data
     * @return[en] The parsed CompressedTexture (usable as a material map); throws on parse failure
     *
     * @explain[zh-cn] 供无法读取引擎文件系统的上层（如宿主 VFS）用字节直接加载压缩纹理；
     * 内部复用 parse 与 CompressedTexture 组装逻辑，与 load() 一致但不读文件。
     * @explain[en] Lets upper layers that cannot use the engine filesystem (e.g. host VFS)
     * load compressed textures from bytes; reuses the same parse + CompressedTexture assembly
     * as load() without reading a file.
     */
    public func loadFromBytes(buffer: Array<UInt8>): CompressedTexture {
        let texData = this.parse(buffer, false)
        if (texData.size == 0) {
            throw Exception("CompressedTextureLoader: parse failed")
        }
        let width = _texDataInt(texData, "width", 0)
        let height = _texDataInt(texData, "height", 0)
        if (width <= 0 || height <= 0) {
            throw Exception("CompressedTextureLoader: invalid texture size ${width}x${height}")
        }
        let format = _texDataInt(texData, "format", RGBAFormat)
        let compressedTexture = CompressedTexture(Array<UInt8>(), width, height, format: format)
        if (let Some(v) <- texData.get("mipmapCount")) {
            match (v) {
                case i: Int64 => if (i == 1) { compressedTexture.minFilter = LinearFilter }
                case f: Float64 => if (Int64(f) == 1) { compressedTexture.minFilter = LinearFilter }
                case _ => ()
            }
        }
        if (let Some(v) <- texData.get("mipmaps")) {
            match (v) {
                case list: ArrayList<Any> =>
                    compressedTexture.mipmaps = list
                    if (list.size <= 1) { compressedTexture.minFilter = LinearFilter }
                case _ => ()
            }
        }
        compressedTexture.needsUpdate = true
        return compressedTexture
    }

    /**
     * @param[zh-cn] buffer 原始二进制数据
     * @param[zh-cn] isCubemap 是否为立方体贴图
     * @return[zh-cn] 纹理数据对象
     *
     * @param[en] buffer Raw binary data
     * @param[en] isCubemap Whether it is a cubemap
     * @return[en] Texture data object
     *
     * 解析二进制数据为纹理数据（抽象方法，必须由子类覆写；基类直接调用会抛出异常）
     */
    public open func parse(buffer: Array<UInt8>, isCubemap: Bool): HashMap<String, Any> {
        throw Exception("CompressedTextureLoader.parse: not implemented, override in subclass")
    }
}

// 从 texData HashMap 中读取整数值（兼容 Int64/Float64）
internal func _texDataInt(map: HashMap<String, Any>, key: String, defaultVal: Int64): Int64 {
    if (let Some(v) <- map.get(key)) {
        match (v) {
            case i: Int64 => return i
            case f: Float64 => return Int64(f)
            case _ => return defaultVal
        }
    }
    return defaultVal
}