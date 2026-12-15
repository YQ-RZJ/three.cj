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
 * @file[zh-cn] RenderPixelatedPass 像素化渲染 pass
 * @brief[zh-cn] 像素化渲染 pass —— 低分辨率 beauty 渲染 + 深度/法线边缘检测的像素化风格
 * @explain[zh-cn] 算法（完整实现）：
 *         1. beauty pass：场景渲染到低分辨率 beauty RT（RGBA16F + D24，Nearest 采样）
 *         2. 深度 pass：场景 NDC 深度渲到深度 RT（aodepth，gl_FragCoord.z → RGBA32F）
 *         3. 法线 pass：场景 view 空间法线渲到法线 RT（normal shader，0.5+0.5 编码）
 *         4. 合成 pass：全屏四边形放大采样 beauty，深度/法线边缘检测生成 Strength：
 *            - dei = depthEdgeIndicator（4 邻域深度差 → smoothstep 阈值 → floor/2 离散化）
 *            - nei = normalEdgeIndicator（4 邻域法线差 × 深度指示 × 法线偏差偏置）
 *            - Strength = dei>0 ? (1 - depthEdgeStrength*dei) : (1 + normalEdgeStrength*nei)
 *            - gl_FragColor = texel * Strength（边缘暗化，中心保持）
 *         流程：
 *         - 低分辨率（width/pixelSize × height/pixelSize）渲染全部中间 RT
 *         - 合成时把低分辨率 beauty 放大回全屏 → 像素化（马赛克）效果
 *         - setSize 时按 pixelSize 计算低分辨率尺寸；setPixelSize 动态调整
 *         渲染差异：
 *         - beauty/normal 复用 PostProcessingShaders 几何 shader（aodepth/normal）自建几何
 *           直接 submit（走"自建几何 + shader override"路径，避免渲染线程并发改写
 *           mesh.material 风险，参照 SSRPass/GTAOPass 范式）。
 *         - 深度 attachment 不可直接采样，故单独 aodepth pass 渲 NDC 深度到 RGBA32F 深度 RT
 *           （对齐 GTAO/SSR 范式）。
 *         - uniforms 是 float（normalEdgeStrength/depthEdgeStrength）与 vec4（resolution）；
 *           bgfx 最小单位 vec4：u_normalEdgeStrength/u_depthEdgeStrength（vec4.x=值）、
 *           u_resolution（xy=低分辨率尺寸, zw=1/尺寸）。
 *         - tDiffuse/tDepth/tNormal 是 sampler2D；bgfx 绑 stage 0/1/2。
 *         - 低分辨率 RT NearestFilter；bgfx 用 MIN_POINT|MAG_POINT。
 *         - bgfx view id 全局稀缺，本 pass 用 PIXELATED_VIEW_ID_BASE=230（避开既有硬编码段：
 *           SSAO 160 / SSR 176 / Bloom 200~212 / ShaderPass 200~209 / SavePass 210 /
 *           TexturePass 211 / OutputPass 212 / FXAA 213 / SMAA 214~216 / SSAA 217 /
 *           TAA 219~220 / Afterimage 221~223 / FilmPass 224 / GlitchPass 225 /
 *           DotScreenPass 226 / HalftonePass 227 / BokehPass 228~229）。
 *           +0=beauty, +1=深度, +2=法线, +3=合成。
 *         用法：
 *         let pixelatedPass = RenderPixelatedPass(6, scene, camera)
 *         composer.addPass(pixelatedPass)
 *         运行时调参：pixelatedPass.pixelSize / normalEdgeStrength / depthEdgeStrength
 *
 * @file[en] RenderPixelatedPass pixelated render pass
 * @brief[en] Pixelated render pass - low-resolution beauty render + depth/normal edge detection pixelation style
 * @explain[en] Algorithm (full non-simplified port):
 *         1. Beauty pass: scene rendered to a low-resolution beauty RT (RGBA16F + D24, Nearest sampling)
 *         2. Depth pass: scene NDC depth rendered to a depth RT (aodepth, gl_FragCoord.z → RGBA32F)
 *         3. Normal pass: scene view-space normals rendered to a normal RT (normal shader, 0.5+0.5 encoding)
 *         4. Composite pass: full-screen quad upscales beauty, depth/normal edge detection generates Strength:
 *             - dei = depthEdgeIndicator (4-neighbor depth diff → smoothstep threshold → floor/2 discretization)
 *             - nei = normalEdgeIndicator (4-neighbor normal diff × depth indicator × normal deviation bias)
 *             - Strength = dei>0 ? (1 - depthEdgeStrength*dei) : (1 + normalEdgeStrength*nei)
 *             - gl_FragColor = texel * Strength (edges darkened, center preserved)
 *          Flow:
 *          - All intermediate RTs are rendered at low resolution (width/pixelSize × height/pixelSize)
 *          - On composite the low-res beauty is upscaled back to full screen → pixelated (mosaic) effect
 *          - setSize computes the low-res size from pixelSize; setPixelSize adjusts dynamically
 *          renderers differences:
 *          - beauty/normal reuse the PostProcessingShaders geometry shaders (aodepth/normal) with
 *            self-built geometry submitted directly (the "self-built geometry + shader override" path, avoiding
 *            render-thread concurrent mutation of mesh.material, following the SSRPass/GTAOPass pattern).
 *          - Depth attachments cannot be sampled directly, so a separate aodepth pass renders NDC depth to an
 *            RGBA32F depth RT (following the GTAO/SSR pattern).
 *          - Uniforms are float (normalEdgeStrength/depthEdgeStrength) and vec4 (resolution);
 *            bgfx minimum unit is vec4: u_normalEdgeStrength/u_depthEdgeStrength (vec4.x=value),
 *            u_resolution (xy=low-res size, zw=1/size).
 *          - tDiffuse/tDepth/tNormal are sampler2D; bgfx binds stages 0/1/2.
 *          - Low-res RTs use NearestFilter; bgfx uses MIN_POINT|MAG_POINT.
 *          - bgfx view ids are globally scarce; this pass uses PIXELATED_VIEW_ID_BASE=230 (avoiding existing hardcoded ranges:
 *            SSAO 160 / SSR 176 / Bloom 200~212 / ShaderPass 200~209 / SavePass 210 /
 *            TexturePass 211 / OutputPass 212 / FXAA 213 / SMAA 214~216 / SSAA 217 /
 *            TAA 219~220 / Afterimage 221~223 / FilmPass 224 / GlitchPass 225 /
 *            DotScreenPass 226 / HalftonePass 227 / BokehPass 228~229).
 *            +0=beauty, +1=depth, +2=normal, +3=composite.
 *          Usage:
 *          let pixelatedPass = RenderPixelatedPass(6, scene, camera)
 *          composer.addPass(pixelatedPass)
 *          Runtime tuning: pixelatedPass.pixelSize / normalEdgeStrength / depthEdgeStrength
 *
 * @package pixelated
 */

package pixelated

import three.renderers.common.*
import three.renderers.postprocessing.ScenePass
import three.renderers.postprocessing.PostProcessingShaders
import three.utils.safe.IReleasable
import three.renderers.ThreeRenderer
import three.utils.memory.PtrArray
import three.utils.log.*
import three.utils.log.macros.*
import three.scene.scenegraph.Scene
import three.renderers.cameras.Camera
import three.scene.entity.Mesh
import three.scene.objects.Object3D
import three.renderers.geometry.BufferGeometry
import std.collection.*
import three.profiler.*
import three.profiler.macros.*

/**
 * @brief[zh-cn] 像素化渲染 pass
 * @explain[zh-cn] 内部 4 遍：beauty（低分辨率场景渲染）→ 深度（aodepth）→ 法线（normal）→
 *         合成（pixelated，边缘检测 + 放大采样）。
 *
 * @brief[en] Pixelated render pass
 * @explain[en] Four internal passes: beauty (low-res scene render) → depth (aodepth) → normal (normal) →
 *         composite (pixelated, edge detection + upscale sampling).
 * pixelSize/normalEdgeStrength/depthEdgeStrength 以 public 字段暴露，运行时修改字段 → render() 内每帧同步到 bgfx uniform。
 */
public class RenderPixelatedPass <: ScenePass {
    /**
     * 像素尺寸（每个输出像素对应的低分辨率像素数，如 6 → 1/6 分辨率）。
     */
    public var pixelSize: Int64

    /**
     * 法线边缘强度 [0,1]。
     */
    public var normalEdgeStrength: Float64

    /**
     * 深度边缘强度 [0,1]。
     */
    public var depthEdgeStrength: Float64

    /** 低分辨率尺寸（width/pixelSize, height/pixelSize） */
    private var _renderWidth: Int64 = 0
    private var _renderHeight: Int64 = 0

    // ===== 低分辨率 RT（beauty / 深度 / 法线） =====

    /** beauty RT color（RGBA16F，低分辨率） */
    private var _beautyTex: GfxTextureHandle = GfxTextureHandle.INVALID

    /** beauty RT 的 depth attachment（D24，beauty pass 深度测试用） */
    private var _beautyDepthTex: GfxTextureHandle = GfxTextureHandle.INVALID

    /** beauty RT frame buffer */
    private var _beautyFB: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID

    /** 深度 RT color（RGBA32F，NDC 深度）。对齐 GTAO/SSR 独立深度 RT 范式 */
    private var _depthTex: GfxTextureHandle = GfxTextureHandle.INVALID

    /** 深度 RT 的 depth attachment（D24） */
    private var _depthDepthTex: GfxTextureHandle = GfxTextureHandle.INVALID

    /** 深度 RT frame buffer */
    private var _depthFB: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID

    /** 法线 RT color（RGBA16F，0.5+0.5 编码 view 空间法线） */
    private var _normalTex: GfxTextureHandle = GfxTextureHandle.INVALID

    /** 法线 RT 的 depth attachment（D24，法线 pass 深度测试用） */
    private var _normalDepthTex: GfxTextureHandle = GfxTextureHandle.INVALID

    /** 法线 RT frame buffer */
    private var _normalFB: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID

    // ===== shader 编译状态 =====

    /** pixelated shader 是否已编译 */
    private var _pixelatedCompiled: Bool = false

    /** pixelated program handle 缓存 */
    private var _pixelatedProg: Option<GfxProgramHandle> = None

    /**
     * 分配给本 pass 的 bgfx view ID 段。
     *   +0: beauty pass（场景渲染到低分辨率 beauty RT）
     *   +1: 深度 pass（aodepth 渲 NDC 深度到深度 RT）
     *   +2: 法线 pass（normal 渲 view 法线到法线 RT）
     *   +3: 合成 pass（pixelated 放大 + 边缘检测 → writeBuffer/屏幕）
     * 取 230 起避开 SSAO 160 / SSR 176 / Bloom 200~212 / ShaderPass 200~209 /
     * SavePass 210 / TexturePass 211 / OutputPass 212 / FXAA 213 / SMAA 214~216 /
     * SSAA 217 / TAA 219~220 / Afterimage 221~223 / FilmPass 224 / GlitchPass 225 /
     * DotScreenPass 226 / HalftonePass 227 / BokehPass 228~229。
     */
    public static let PIXELATED_VIEW_ID_BASE: UInt16 = 230u16

    /**
     * 构造 RenderPixelatedPass。
     *
     * @param pixelSize 像素尺寸（默认 6）
     * @param scene 待渲场景
     * @param camera 相机
     * @param normalEdgeStrength 法线边缘强度（默认 0.3）
     * @param depthEdgeStrength 深度边缘强度（默认 0.4）
     */
    public init(
        pixelSize: Int64,
        scene: Scene,
        camera: Camera,
        normalEdgeStrength!: Float64 = 0.3,
        depthEdgeStrength!: Float64 = 0.4
    ) {
        super(scene, camera)
        this.pixelSize = pixelSize
        this.normalEdgeStrength = normalEdgeStrength
        this.depthEdgeStrength = depthEdgeStrength
        // needsSwap=true（Pass 基类默认）
        this.needsSwap = true
        @LogTrace(["pixelated", "RenderPixelatedPass constructed: pixelSize=" + pixelSize.toString() +
                      " normalEdgeStrength=" + normalEdgeStrength.toString() +
                      " depthEdgeStrength=" + depthEdgeStrength.toString()])
        // 终结器兜底：GC 回收时自动执行 dispose()（函数值捕获 this，非 open 类构造器允许）
        this._finalizerFallback = Some({ => let _ = this.release() })
    }

    /**
     * 设置 pass 尺寸。
     * 按 pixelSize 计算低分辨率尺寸，重建全部低分辨率 RT。
     *
     * @param width 目标宽（像素）
     * @param height 目标高（像素）
     */
    public override func setSize(width: Int64, height: Int64): Unit {
        if (width != this._width || height != this._height ||
            Int64(width / this.pixelSize) != this._renderWidth ||
            Int64(height / this.pixelSize) != this._renderHeight) {
            this._destroyRTs()
            super.setSize(width, height)
            this._renderWidth = Int64(width / this.pixelSize)
            this._renderHeight = Int64(height / this.pixelSize)
            @LogTrace(["pixelated", "setSize: ${width}x${height} → render ${this._renderWidth}x${this._renderHeight}" +
                          " (pixelSize=" + this.pixelSize.toString() + ")"])
        }
    }

    /**
     * 设置像素尺寸（动态调整低分辨率）。
     *
     * @param pixelSize 新的像素尺寸
     */
    public func setPixelSize(pixelSize: Int64): Unit {
        if (this.pixelSize != pixelSize) {
            this.pixelSize = pixelSize
            @LogTrace(["pixelated", "setPixelSize: " + pixelSize.toString()])
        }
        // 无论是否变化都重算低分辨率尺寸（恒调 setSize 重建 RT）
        if (this._width > 0 && this._height > 0) {
            this.setSize(this._width, this._height)
        }
    }

    // ===== RT 创建/销毁 =====

    /**
     * 创建低分辨率 RT（beauty RGBA16F+D24 / 深度 RGBA32F+D24 / 法线 RGBA16F+D24）。
     */
    private func _ensureRTs(renderer: ThreeRenderer): Unit {
        if (this._renderWidth <= 0 || this._renderHeight <= 0) { return }
        if (this._beautyTex.isValid) { return }

        @LogTrace(["pixelated", "_ensureRTs: creating low-res RTs ${this._renderWidth}x${this._renderHeight}"])

        // 低分辨率 RT 统一使用点采样（最近邻），避免放大插值
        let pointFlags: UInt64 = GfxTextureFlag.RT | GfxTextureFlag.SAMPLER_U_CLAMP |
            GfxTextureFlag.SAMPLER_V_CLAMP | GfxTextureFlag.SAMPLER_MIN_POINT | GfxTextureFlag.SAMPLER_MAG_POINT
        let rtW = this._renderWidth
        let rtH = this._renderHeight

        // beauty RT：RGBA16F（HalfFloatType）+ D24 depth attachment
        let beautyTex = this.createColorRT(renderer, GfxTextureFormat.RGBA16F, flags: pointFlags, width: rtW, height: rtH)
        this._beautyTex = beautyTex
        let beautyDepthTex = this.createDepthRT(renderer, flags: pointFlags, width: rtW, height: rtH)
        this._beautyDepthTex = beautyDepthTex
        this._beautyFB = this.createFrameBufferWithDepth(renderer, beautyTex, beautyDepthTex)
        @LogTrace(["pixelated", "  beautyFB created: beautyTex=${beautyTex.idx} beautyDepthTex=${beautyDepthTex.idx}"])

        // 深度 RT：RGBA32F（存 NDC 深度 gl_FragCoord.z）+ D24 depth attachment
        let depthTex = this.createColorRT(renderer, GfxTextureFormat.RGBA32F, flags: pointFlags, width: rtW, height: rtH)
        this._depthTex = depthTex
        let depthDepthTex = this.createDepthRT(renderer, flags: pointFlags, width: rtW, height: rtH)
        this._depthDepthTex = depthDepthTex
        this._depthFB = this.createFrameBufferWithDepth(renderer, depthTex, depthDepthTex)
        @LogTrace(["pixelated", "  depthFB created: depthTex=${depthTex.idx} depthDepthTex=${depthDepthTex.idx}"])

        // 法线 RT：RGBA16F（0.5+0.5 编码 view 空间法线）+ D24 depth attachment
        let normalTex = this.createColorRT(renderer, GfxTextureFormat.RGBA16F, flags: pointFlags, width: rtW, height: rtH)
        this._normalTex = normalTex
        let normalDepthTex = this.createDepthRT(renderer, flags: pointFlags, width: rtW, height: rtH)
        this._normalDepthTex = normalDepthTex
        this._normalFB = this.createFrameBufferWithDepth(renderer, normalTex, normalDepthTex)
        @LogTrace(["pixelated", "  normalFB created: normalTex=${normalTex.idx} normalDepthTex=${normalDepthTex.idx}"])
    }

    /** 销毁全部低分辨率 RT（setSize 重建或 dispose 时调用） */
    private func _destroyRTs(): Unit {
        if (let Some(renderer) <- this._renderer) {
            this.destroyFrameBuffer(renderer, this._beautyFB)
            this.destroyFrameBuffer(renderer, this._depthFB)
            this.destroyFrameBuffer(renderer, this._normalFB)
            this.destroyTexture(renderer, this._beautyTex)
            this.destroyTexture(renderer, this._beautyDepthTex)
            this.destroyTexture(renderer, this._depthTex)
            this.destroyTexture(renderer, this._depthDepthTex)
            this.destroyTexture(renderer, this._normalTex)
            this.destroyTexture(renderer, this._normalDepthTex)
            this._beautyFB = GfxFrameBufferHandle.INVALID
            this._depthFB = GfxFrameBufferHandle.INVALID
            this._normalFB = GfxFrameBufferHandle.INVALID
            this._beautyTex = GfxTextureHandle.INVALID
            this._beautyDepthTex = GfxTextureHandle.INVALID
            this._depthTex = GfxTextureHandle.INVALID
            this._depthDepthTex = GfxTextureHandle.INVALID
            this._normalTex = GfxTextureHandle.INVALID
            this._normalDepthTex = GfxTextureHandle.INVALID
        }
    }

    // ===== shader 编译 =====

    /**
     * 编译 pixelated shader（合成 pass 用）。
     */
    private func _compilePixelated(): Option<GfxProgramHandle> {
        if (let Some(sp) <- PostProcessingShaders.get("pixelated")) {
            if (!this._pixelatedCompiled) {
                sp.compile()
                this._pixelatedProg = Some(sp.gfxProgramHandle)
                this._pixelatedCompiled = true
                @LogTrace(["pixelated", "pixelated shader compiled: prog.idx=" +
                              sp.gfxProgramHandle.idx.toString()])
            }
            return this._pixelatedProg
        } else {
            @LogTrace(["pixelated", "pixelated shader not registered"])
            return None
        }
    }


    /**
     * 合成 pass：pixelated shader 全屏四边形，放大采样 beauty + 深度/法线边缘检测。
     *
     * 输出目标：renderToScreen=true（最后一个 enabled pass）→ swap chain；否则 → writeBuffer。
     */
    private func _renderComposite(
        renderer: ThreeRenderer,
        readBuffer: GfxFrameBufferHandle,
        writeBuffer: GfxFrameBufferHandle,
        viewId: UInt16
    ): Unit {
        let w = UInt16(this._width)
        let h = UInt16(this._height)
        this.setViewport(renderer, viewId, 0u16, 0u16, w, h)

        if (this.renderToScreen) {
            this.setRenderTarget(renderer, viewId, GfxFrameBufferHandle.INVALID)
        } else {
            this.setRenderTarget(renderer, viewId, writeBuffer)
        }
        this.clearRenderTarget(renderer, viewId, GfxClearFlag.COLOR, 0x00000000u32, depth: 1.0f32, stencil: 0u8)

        if (let Some(prog) <- this._compilePixelated()) {
            if (!prog.isValid) {
                @LogTrace(["pixelated", "composite pass: pixelated program compile FAILED"])
                return
            }

            let uniforms = this._passUniforms()

            // stage 0 = tDiffuse（低分辨率 beauty RT 的 color 0）
            let uDiffuse = uniforms.createUniform("tDiffuse", GfxUniformType.Sampler)
            this.bindTexture(renderer, 0u8, uDiffuse, this._beautyTex, 0u32)
            // stage 1 = tDepth（深度 RT 的 color 0）
            let uDepth = uniforms.createUniform("tDepth", GfxUniformType.Sampler)
            this.bindTexture(renderer, 1u8, uDepth, this._depthTex, 0u32)
            // stage 2 = tNormal（法线 RT 的 color 0）
            let uNormal = uniforms.createUniform("tNormal", GfxUniformType.Sampler)
            this.bindTexture(renderer, 2u8, uNormal, this._normalTex, 0u32)

            // resolution（vec4: xy=低分辨率尺寸, zw=1/尺寸）
            // 复用上传槽位（原实现每帧新建 3 块原生上传缓冲 + 3 个数组字面量）
            let uRes = uniforms.createUniform("u_resolution", GfxUniformType.Vec4)
            let rw = Float64(this._renderWidth)
            let rh = Float64(this._renderHeight)
            this._setVec4Uniform(renderer, uRes, 0, rw, rh, 1.0 / rw, 1.0 / rh)

            // normalEdgeStrength / depthEdgeStrength（vec4.x=值）
            let uNes = uniforms.createUniform("u_normalEdgeStrength", GfxUniformType.Vec4)
            this._setScalarUniform(renderer, uNes, 1, this.normalEdgeStrength)

            let uDes = uniforms.createUniform("u_depthEdgeStrength", GfxUniformType.Vec4)
            this._setScalarUniform(renderer, uDes, 3, this.depthEdgeStrength)

            // 全屏 quad submit（覆盖写 state）
            this.submitQuad(viewId, prog)

            @LogTrace(["pixelated", "composite pass: view=" + viewId.toString() +
                          " render=${this._renderWidth}x${this._renderHeight}" +
                          " full=${this._width}x${this._height}" +
                          " normalEdgeStrength=" + this.normalEdgeStrength.toString() +
                          " depthEdgeStrength=" + this.depthEdgeStrength.toString() +
                          " beautyTex=${this._beautyTex.idx} depthTex=${this._depthTex.idx} normalTex=${this._normalTex.idx}"])
        } else {
            @LogTrace(["pixelated", "composite pass: pixelated shader compile failed, skip pass"])
        }
    }

    // ===== Pass.render 入口 =====

    /**
     * 执行 RenderPixelatedPass。
     *
     * 流程：
     *   1. beauty pass（view+0）：场景渲染到低分辨率 beauty RT
     *   2. 深度 pass（view+1）：aodepth 渲 NDC 深度到深度 RT
     *   3. 法线 pass（view+2）：normal 渲 view 法线到法线 RT
     *   4. 合成 pass（view+3）：pixelated 放大采样 + 边缘检测 → writeBuffer（或上屏）
     *
     * @param renderer 渲染器
     * @param writeBuffer 写 buffer（本 pass 的输出目标）
     * @param readBuffer 读 buffer（本 pass 不用，beauty 自渲）
     * @param deltaTime 帧间隔
     */
    @Zone[pixelated.RenderPixelatedPass.render, name=renderPixelatedPass]
    public override func render(
        renderer: ThreeRenderer,
        writeBuffer: GfxFrameBufferHandle,
        readBuffer: GfxFrameBufferHandle,
        deltaTime: Float64
    ): Unit {
        if (!this.enabled) { return }
        this._renderer = Some(renderer)
        // 尺寸未设置时默认取渲染器尺寸（composer.setSize 会转发，但防御性兜底）
        let wasUnset = this._width <= 0 || this._height <= 0
        this.ensureRenderSize(renderer)
        if (wasUnset) {
            this._renderWidth = Int64(this._width / this.pixelSize)
            this._renderHeight = Int64(this._height / this.pixelSize)
        }

        this._ensureRTs(renderer)
        if (!this._beautyFB.isValid) {
            @LogTrace(["pixelated", "render: _ensureRTs failed, beautyFB invalid"])
            return
        }

        let baseView = RenderPixelatedPass.PIXELATED_VIEW_ID_BASE
        let rtW = this._renderWidth
        let rtH = this._renderHeight

        // ===== 1. beauty pass（view+0）：低分辨率场景色 =====
        this.renderSceneNormals(renderer, baseView, this._beautyFB,
            clearColor: 0x00101018u32, withNormalMatrix: false, width: rtW, height: rtH, tag: "pixelated")
        // ===== 2. 深度 pass（view+1）：基础 pass 渲 NDC 深度 =====
        this.renderSceneDepth(renderer, UInt16(UInt16(baseView) + 1u16), this._depthFB,
            width: rtW, height: rtH, tag: "pixelated")
        // ===== 3. 法线 pass（view+2）：基础 pass 渲 view 空间法线 =====
        this.renderSceneNormals(renderer, UInt16(UInt16(baseView) + 2u16), this._normalFB,
            width: rtW, height: rtH, tag: "pixelated")
        // ===== 4. 合成 pass（view+3）=====
        this._renderComposite(renderer, readBuffer, writeBuffer, UInt16(UInt16(baseView) + 3u16))

        @LogTrace(["pixelated", "render done: pixelSize=" + this.pixelSize.toString() +
                      " render=${this._renderWidth}x${this._renderHeight}" +
                      " full=${this._width}x${this._height}"])
    }

    /**
     * 释放 RenderPixelatedPass 占用的所有 GPU 资源。
     * shader program 由 PostProcessingShaders 全局管理，不在此 dispose。
     * 全屏 quad 由 EffectComposer 持单例统一管理，不在此 dispose。
     */
    public override func release(): Bool {
        this._destroyRTs()
        // 全屏 quad 由 EffectComposer 持单例统一管理；场景几何体缓存与基类 uniform 缓存由基类释放。
        let _ = super.release()
        @LogTrace(["pixelated", "released"])
        return true
    }
}
