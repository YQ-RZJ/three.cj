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
 * @file[zh-cn] ImageLoader 图片加载器
 * @brief[zh-cn] 用于加载图片资源
 * @explain[zh-cn] 仓颉侧无浏览器 Image 对象，使用 bgfx4cj.bimg 解码图片字节为 RGBA8，返回 Source（含 data/width/height）。支持 Cache 缓存、manager.resolveURL、path 拼接。
 *
 * @file[en] ImageLoader  Image loader
 * @brief[en] For loading image resources
 * @explain[en] Cangjie side has no browser Image object; uses bgfx4cj.bimg to decode image bytes to RGBA8, returning Source (with data/width/height). Supports Cache, manager.resolveURL, path concatenation.
 */
package three.resource.loader

import three.core._interfaces.ILoadResult
import three.resource.cache.*
import three.renderers.textures.Source
import three.renderers.textures.DataTexture
import three.utils.log.*
import three.utils.log.macros.*
import three.utils.memory.AutoFreePtr
import three._vendor.bgfx4cj.bimg.*
import std.collection.*
import std.fs.*
import std.io.*

/**
 * @brief[zh-cn] 图片加载器，用于加载图片资源
 * @explain[zh-cn] 仓颉侧通过 bimg_image_parse_decode_cj 将图片字节解码为 RGBA8，返回 Source（data 为解码像素、width/height 为图像尺寸）。
 *
 * @brief[en] Image loader, for loading image resources
 * @explain[en] Cangjie side decodes image bytes to RGBA8 via bimg_image_parse_decode_cj, returning Source (data as decoded pixels, width/height as image dimensions).
 *
 * @extends Loader
 */
public class ImageLoader <: Loader {
    public init(manager: LoadingManager) {
        super(manager: manager)
    }

    public init() {
        super()
    }

    /**
     * @param[zh-cn] url 图片文件路径
     * @param[zh-cn] onLoad 加载完成回调，参数为 Source（data=RGBA8 像素、width/height 尺寸）
     * @param[zh-cn] onProgress 进度回调
     * @param[zh-cn] onError 错误回调
     *
     * @param[en] url Image file path
     * @param[en] onLoad Load complete callback, parameter is Source (data=RGBA8 pixels, width/height dimensions)
     * @param[en] onProgress Progress callback
     * @param[en] onError Error callback
     *
     * 开始加载图片
     * 使用 std.fs.File.readFrom 读取图片文件，并用 bimg 解码为 RGBA8
     */
    public override func load(url: String, onLoad: (ILoadResult) -> Unit, onProgress: (Int64) -> Unit, onError: (String) -> Unit): Unit {
        
        var resolvedUrl = url
        if (this.path != "") { resolvedUrl = this.path + resolvedUrl }

        
        resolvedUrl = this.manager.resolveURL(resolvedUrl)

        
        let cacheKey = "image:" + resolvedUrl
        let cached = Cache.get(cacheKey)

        
        if (cached.isSome()) {
            this.manager.itemStart(resolvedUrl)
            onLoad(cached.getOrThrow())
            this.manager.itemEnd(resolvedUrl)
            return
        }

        try {
            this.manager.itemStart(resolvedUrl)

            let bytes = readResourceBytes(resolvedUrl)

            
            let source = _decodeImage(bytes)
            if (source.isNone()) {
                throw IOException("ImageLoader: 图片解码失败 " + resolvedUrl)
            }

            
            Cache.add(cacheKey, source.getOrThrow())

            this.manager.itemEnd(resolvedUrl)
            onLoad(source.getOrThrow())
        } catch (e: Exception) {
            
            Cache.remove(cacheKey)
            // itemError 内部已计入完成，勿再调用 itemEnd（否则重复计数）
            this.manager.itemError(resolvedUrl)
            onError(e.toString())
        }
    }

    /**
     * @param[zh-cn] bytes 图片文件原始字节（PNG/JPEG/BMP/TGA 等）
     * @return[zh-cn] 解码成功返回 RGBA8 的 DataTexture（可挂 `MeshBasicMaterial.map`），失败返回 None
     *
     * @brief[en] Decode raw image bytes into a DataTexture (RGBA8) usable as a material map
     * @param[en] bytes Raw image bytes (PNG/JPEG/BMP/TGA etc.)
     * @return[en] A DataTexture on success, None on decode failure
     *
     * @explain[zh-cn] 供无法访问引擎内部 bimg 的宿主/上层用 VFS 字节直接加载贴图：
     * 内部复用 `_decodeImage`（bimg 解码为 RGBA8），再构造 DataTexture。不触达 GPU，
     * 由渲染后端在材质绑定时按 `texture.image` 上传。
     * @explain[en] Lets upper layers that cannot touch the engine's internal bimg load a
     * texture from raw bytes: reuses `_decodeImage` (bimg → RGBA8) then builds a DataTexture.
     * No GPU access here; the render backend uploads `texture.image` when binding the material.
     */
    public func loadFromBytes(bytes: Array<UInt8>): Option<DataTexture> {
        match (this._decodeImage(bytes)) {
            case Some(src) => Some(DataTexture(src.data, src.width, src.height))
            case None => None
        }
    }

    /**
     * @param[zh-cn] bytes 图片文件原始字节（PNG/JPEG/BMP/TGA 等）
     * @return[zh-cn] Option<Source>，解码失败返回 None
     *
     * @param[en] bytes Raw image file bytes (PNG/JPEG/BMP/TGA etc.)
     * @return[en] Option<Source>, returns None if decoding fails
     *
     * 内置 bimg 解码：先取图片原生格式（零拷贝），再按格式展开为 RGBA8 构造 Source
     * 使用 bimg 调用范式（allocator → parse_decode → 读 ImageContainer → free）
     */
    private func _decodeImage(bytes: Array<UInt8>): Option<Source> {
        if (bytes.size == 0) { return None }
        let allocator = bimg_get_default_allocator_cj()
        let dataPtrHolder = AutoFreePtr<UInt8>(unsafe { LibC.malloc<UInt8>(count: Int64(bytes.size)) })
        let dataPtr = dataPtrHolder.get()
        unsafe {
            for (i in 0..bytes.size) { (dataPtr + i).write(bytes[i]) }
        }
        // 传入 TextureFormat.Count 表示保留图片原生格式，此时 bimg::imageParse 直接返回解码结果（零拷贝）。
        // 若直接传 RGBA8，bimg::imageConvert 会把灰度+Alpha(RG8) 解成 (灰度,0,0,1)，alpha 丢失。
        let ic = bimg_image_parse_decode_cj(allocator, unsafe { CPointer<Unit>(dataPtr) }, UInt32(bytes.size), TextureFormat.Count.value(), CPointer<BimgError>())
        dataPtrHolder.dispose()
        if (ic.isNull()) {
            return None
        }
        let imgWidth = bimg_ic_get_width_cj(ic)
        let imgHeight = bimg_ic_get_height_cj(ic)
        let imgFormat = bimg_ic_get_format_cj(ic)
        let imgData = bimg_ic_get_data_cj(ic)
        let imgSize = bimg_ic_get_size_cj(ic)
        if (imgWidth == 0u32 || imgHeight == 0u32 || imgSize == 0u32) {
            bimg_image_free_cj(ic)
            return None
        }
        // 复制原生像素数据到仓颉数组
        let rawData = Array<UInt8>(Int64(imgSize), { i =>
            unsafe { (CPointer<UInt8>(imgData) + i).read() }
        })
        let pixelCount = Int64(imgWidth) * Int64(imgHeight)
        let rgbaData = match (TextureFormat.fromValue(imgFormat)) {
            case TextureFormat.RGBA8 | TextureFormat.BGRA8 | TextureFormat.RGB8 | TextureFormat.RG8 | TextureFormat.R8 =>
                _expand8Bit(rawData, imgFormat, pixelCount)
            // 16 位及其它格式交由 bimg 官方转换通道
            case _ => _convertToRgba8(allocator, imgData, imgFormat, imgWidth, imgHeight, pixelCount)
        }
        // 释放 ImageContainer
        bimg_image_free_cj(ic)
        return Some(Source(data: rgbaData, width: Int64(imgWidth), height: Int64(imgHeight)))
    }

    /**
     * @param[zh-cn] raw 原生像素字节（8 位/通道）
     * @param[zh-cn] format bimg 原生纹理格式值
     * @param[zh-cn] pixelCount 像素数量
     * @return[zh-cn] 展开后的 RGBA8 像素数组
     *
     * @param[en] raw Native pixel bytes (8 bit per channel)
     * @param[en] format bimg native texture format value
     * @param[en] pixelCount Number of pixels
     * @return[en] Expanded RGBA8 pixel array
     *
     * 8 位通道格式展开为 RGBA8：单通道灰度铺满 RGB、双通道的第二通道作为 alpha
     */
    private func _expand8Bit(raw: Array<UInt8>, format: UInt32, pixelCount: Int64): Array<UInt8> {
        let rgba = Array<UInt8>(pixelCount * 4, repeat: 0u8)
        match (TextureFormat.fromValue(format)) {
            case TextureFormat.RGBA8 =>
                for (i in 0..pixelCount * 4) { rgba[i] = raw[i] }
            case TextureFormat.BGRA8 =>
                for (i in 0..pixelCount) {
                    rgba[i * 4] = raw[i * 4 + 2]
                    rgba[i * 4 + 1] = raw[i * 4 + 1]
                    rgba[i * 4 + 2] = raw[i * 4]
                    rgba[i * 4 + 3] = raw[i * 4 + 3]
                }
            case TextureFormat.RGB8 =>
                for (i in 0..pixelCount) {
                    rgba[i * 4] = raw[i * 3]
                    rgba[i * 4 + 1] = raw[i * 3 + 1]
                    rgba[i * 4 + 2] = raw[i * 3 + 2]
                    rgba[i * 4 + 3] = 255
                }
            case TextureFormat.RG8 =>
                // PNG color type 4（灰度+Alpha）：灰度铺满 RGB，第二通道作为 alpha
                for (i in 0..pixelCount) {
                    let g = raw[i * 2]
                    rgba[i * 4] = g
                    rgba[i * 4 + 1] = g
                    rgba[i * 4 + 2] = g
                    rgba[i * 4 + 3] = raw[i * 2 + 1]
                }
            case _ =>
                // TextureFormat.R8：纯灰度，不透明
                for (i in 0..pixelCount) {
                    let g = raw[i]
                    rgba[i * 4] = g
                    rgba[i * 4 + 1] = g
                    rgba[i * 4 + 2] = g
                    rgba[i * 4 + 3] = 255
                }
        }
        return rgba
    }

    /**
     * @param[zh-cn] allocator bimg 分配器
     * @param[zh-cn] src 原生像素数据指针
     * @param[zh-cn] srcFormat 原生纹理格式值
     * @param[zh-cn] width 图像宽度
     * @param[zh-cn] height 图像高度
     * @param[zh-cn] pixelCount 像素数量
     * @return[zh-cn] RGBA8 像素数组
     *
     * @param[en] allocator bimg allocator
     * @param[en] src Native pixel data pointer
     * @param[en] srcFormat Native texture format value
     * @param[en] width Image width
     * @param[en] height Image height
     * @param[en] pixelCount Number of pixels
     * @return[en] RGBA8 pixel array
     *
     * 兜底转换：通过 bimg_image_convert_alloc_cj 将非 8 位单/双通道格式转为 RGBA8
     */
    private func _convertToRgba8(allocator: CPointer<BimgAllocator>, src: CPointer<Unit>, srcFormat: UInt32, width: UInt32, height: UInt32, pixelCount: Int64): Array<UInt8> {
        let dstSize = pixelCount * 4
        let dstHolder = AutoFreePtr<UInt8>(unsafe { LibC.malloc<UInt8>(count: dstSize) })
        let dst = dstHolder.get()
        unsafe {
            for (i in 0..dstSize) { (dst + i).write(0u8) }
        }
        bimg_image_convert_alloc_cj(allocator, unsafe { CPointer<Unit>(dst) }, TextureFormat.RGBA8.value(), src, srcFormat, width, height, 1u32)
        let rgba = Array<UInt8>(dstSize, { i =>
            unsafe { (dst + i).read() }
        })
        dstHolder.dispose()
        return rgba
    }
}
