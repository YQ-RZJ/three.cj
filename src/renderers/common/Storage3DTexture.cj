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
 * @file[zh-cn] 3D 存储纹理
 * @brief[zh-cn] 可在计算着色器中写入、并可在绘制阶段被 3D 采样器采样的体积纹理资源
 * @explain[zh-cn] bgfx 图形阶段没有 3D SSBO 之外的体积存储，体积数据（烟密度、SDF 等）
 * 的“计算生成 → 绘制采样”只能走“compute 写 3D 纹理 + 图形阶段采样 3D 纹理”。
 * Storage3DTexture 以 `COMPUTE_WRITE` 标志创建 3D 纹理（默认 RGBA32F），GPU 句柄在首次
 * 参与 `Renderer.compute` 的图像绑定时创建并缓存；绘制时可直接把本对象放入
 * `Material.samplerBindings`（以 `SAMPLER3D` 采样），后端复用同一 GPU 句柄而不走 CPU 上传。
 * `release()` 幂等：销毁后端纹理并清空本地缓存。
 *
 * @file[en] Storage 3D Texture
 * @brief[en] A volume texture writable in compute shaders and sampleable by 3D samplers in the draw stage
 * @explain[en] In the bgfx graphics stage there is no volume storage other than 3D textures, so
 * "compute-generated -> draw-sampled" volume data (smoke density, SDF, etc.) can only go through
 * "compute writes a 3D texture + the draw stage samples a 3D texture". Storage3DTexture creates a
 * 3D texture with the `COMPUTE_WRITE` flag (RGBA32F by default); the GPU handle is created and
 * cached on the first image binding in `Renderer.compute`. At draw time the object can be placed
 * directly into `Material.samplerBindings` (sampled via `SAMPLER3D`): the backend reuses the same
 * GPU handle instead of uploading CPU bytes. `release()` is idempotent: it destroys the backend
 * texture and clears the cache.
 */
package three.renderers.common

import three.renderers._gfx.*
import three.renderers._interfaces.IRenderBackend
import three.renderers.textures.Texture
import three.utils.constants.*
import three.utils.safe.IReleasable

/**
 * @brief[zh-cn] 3D 存储纹理类
 * @explain[zh-cn] 继承 Texture 以便直接用于 `Material.samplerBindings`（以 `SAMPLER3D` 采样）；
 * `image` 始终为空（内容由 compute 在 GPU 侧写入），因此绘制阶段采样不会触发 CPU 上传。
 * 自动以 `depth` 标明卷厚度，供后端按 3D 纹理上传/采样。
 *
 * @brief[en] Storage 3D texture class
 * @explain[en] Extends Texture so it can be used directly in `Material.samplerBindings` (sampled via
 * `SAMPLER3D`); `image` is always empty (contents are written on the GPU by compute), so sampling at
 * draw time never triggers a CPU upload. It also records the volume thickness via `depth` so the
 * backend can treat it as a 3D texture.
 */
public open class Storage3DTexture <: Texture & IReleasable {
    /**
     * @brief[zh-cn] GPU 纹理格式（与计算着色器的图像格式一致）
     *
     * @brief[en] GPU texture format (matches the image format in the compute shader)
     */
    public let gfxFormat: GfxTextureFormat

    /**
     * @brief[zh-cn] 卷厚度（texel 数），等价于 `this.depth`
     *
     * @brief[en] Volume thickness in texels, equivalent to `this.depth`
     */
    public let volumeDepth: Int64

    /**
     * @brief[zh-cn] 后端 GPU 句柄缓存（internal：仅引擎内部使用，最小可见性）
     *
     * @brief[en] Cached backend GPU handle (internal: engine-internal only, minimal visibility)
     */
    internal var _handle: GfxTextureHandle = GfxTextureHandle.INVALID

    /**
     * @brief[zh-cn] 创建该句柄的后端引用（release 时用于销毁句柄）
     *
     * @brief[en] Backend that created the handle (used to destroy it on release)
     */
    internal var _backend: ?IRenderBackend = None

    /**
     * @brief[zh-cn] 是否已释放（保证 release 幂等）
     *
     * @brief[en] Whether already released (makes release idempotent)
     */
    private var _released: Bool = false

    /**
     * @brief[zh-cn] 构造 3D 存储纹理
     * @param[zh-cn] width 纹理宽度（texel 数）
     * height 纹理高度（texel 数）
     * depth 纹理厚度（texel 数，最小 1）
     * format GPU 纹理格式，默认 RGBA32F（每 texel 16 字节，适配 float4 数据）
     * wrap UVW 环绕模式，默认 ClampToEdgeWrapping（体积数据不允许跨边界回绕）
     * filter 采样过滤，默认 NearestFilter（精确取 texel，避免插值污染数据）
     *
     * @brief[en] Constructs a 3D storage texture
     * @param[en] width Texture width in texels
     * height Texture height in texels
     * depth Texture depth in texels (min 1)
     * format GPU texture format, default RGBA32F (16 bytes per texel, for float4 data)
     * wrap UVW wrap mode, default ClampToEdgeWrapping (volume data must not wrap)
     * filter Sampling filter, default NearestFilter (exact texel fetch, no interpolation)
     */
    public init(width: Int64, height: Int64, depth: Int64, format!: GfxTextureFormat = GfxTextureFormat.RGBA32F,
        wrap!: Int64 = ClampToEdgeWrapping, filter!: Int64 = NearestFilter) {
        super(
            image: Array<UInt8>(),
            width: width,
            height: height,
            wrapS: wrap,
            wrapT: wrap,
            magFilter: filter,
            minFilter: filter,
            format: RGBAFormat,
            `type`: FloatType
        )
        let d = if (depth < 1) { 1 } else { depth }
        this.kind = "Storage3DTexture"
        this.gfxFormat = format
        this.volumeDepth = d
        this.depth = d
        this.generateMipmaps = false
    }

    /**
     * @brief[zh-cn] 后端 GPU 纹理句柄（未创建或已释放时为 INVALID）
     *
     * @brief[en] Backend GPU texture handle (INVALID before creation or after release)
     */
    public prop gpuHandle: GfxTextureHandle {
        get() {
            this._handle
        }
    }

    /**
     * @brief[zh-cn] 是否仍持有可释放资源
     * @return[zh-cn] 未释放返回 true
     *
     * @brief[en] Whether resources are still held
     * @return[en] true if not yet released
     */
    public override prop releasable: Bool {
        get() {
            !this._released
        }
    }

    /**
     * @brief[zh-cn] 确保 GPU 句柄已创建（首次参与 compute 图像绑定时调用）
     * @explain[zh-cn] 仅在句柄无效时创建，已创建则直接返回；尺寸非法或后端创建失败返回 false。
     * @param[zh-cn] backend 渲染后端
     * @return[zh-cn] 句柄可用返回 true
     *
     * @brief[en] Ensures the GPU handle exists (called on the first compute image binding)
     * @explain[en] Creates the handle only when invalid, otherwise returns immediately; returns false
     * when the size is invalid or backend creation fails.
     * @param[en] backend Render backend
     * @return[en] true when the handle is usable
     */
    internal func ensureGpuHandle(backend: IRenderBackend): Bool {
        if (this._released) {
            return false
        }
        if (this._handle.isValid) {
            return true
        }
        if (this.width <= 0 || this.height <= 0 || this.depth <= 0 ||
            this.width > 2048 || this.height > 2048 || this.depth > 2048) {
            return false
        }
        let handle = backend.createTexture3D(UInt16(this.width), UInt16(this.height), UInt16(this.depth), false,
            this.gfxFormat, this._textureFlags(), None)
        if (!handle.isValid) {
            return false
        }
        this._handle = handle
        this._backend = Some(backend)
        return true
    }

    /**
     * @brief[zh-cn] 纹理创建标志
     * @explain[zh-cn] COMPUTE_WRITE 为必需项；UVW 三轴均按 Clamp 折算，避免体积采样跨越边界
     * 时读到回绕数据。注意：READ_BACK 不能与 COMPUTE_WRITE 组合（D3D11 上回读纹理是 staging
     * 资源，无法同时作为 UAV），因此本类不提供 CPU 回读。
     * @return[zh-cn] bgfx 纹理标志
     *
     * @brief[en] Texture creation flags
     * @explain[en] COMPUTE_WRITE is required; all three axes are folded into CLAMP so that volume
     * sampling across the border never reads wrapped data. Note: READ_BACK cannot be combined with
     * COMPUTE_WRITE (on D3D11 a readback texture is a staging resource and cannot also be a UAV), so
     * this class offers no CPU readback.
     * @return[en] bgfx texture flags
     */
    private func _textureFlags(): UInt64 {
        var flags: UInt64 = GfxTextureFlag.COMPUTE_WRITE
        if (this.wrapS == ClampToEdgeWrapping || this.wrapT == ClampToEdgeWrapping) {
            flags |= GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP | GfxTextureFlag.SAMPLER_W_CLAMP
        }
        return flags
    }

    /**
     * @brief[zh-cn] 释放 GPU 纹理并清空本地缓存（幂等）
     * @return[zh-cn] 本次调用真正执行了释放返回 true；重复调用返回 false
     *
     * @brief[en] Releases the GPU texture and clears the local cache (idempotent)
     * @return[en] true if this call actually released; false on repeat calls
     */
    public override func release(): Bool {
        if (this._released) {
            return false
        }
        this._released = true
        if (this._handle.isValid) {
            if (let Some(backend) <- this._backend) {
                backend.destroyTexture(this._handle)
            }
        }
        this._handle = GfxTextureHandle.INVALID
        this._backend = None
        return true
    }
}
