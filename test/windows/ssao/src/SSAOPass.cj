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
 * @file[zh-cn] SSAOPass 屏幕空间环境光遮蔽（SSAO）后处理 pass
 * @brief[zh-cn] 屏幕空间环境光遮蔽（SSAO）后处理 pass
 * @explain[zh-cn] 以 EffectComposer Pass 链方式注入（对齐 bloom 的 BgfxUnrealBloomPass）：
 *         let composer = EffectComposer(renderer)
 *         composer.addPass(RenderPass(scene, camera))
 *         composer.addPass(SSAOPass(scene, camera))
 *         composer.render()
 *         render() 内部（每帧经 renderer.execBgfx 序列化到渲染线程）：
 *         1. 法线 pass（view SSAO_VIEW_ID_BASE+0）：normal shader 渲场景法线到法线 RT
 *         2. 深度 pass（view +1）：depth shader 渲场景深度到深度 RT
 *         3. SSAO 计算 pass（view +2）：全屏四边形采样法线/深度/噪声 + kernel，输出遮蔽
 *         4. blur pass（view +3）：5x5 平均模糊遮蔽
 *         5. apply pass（view +4）：采样 readBuffer（场景）与 blur 遮蔽图，输出 sceneColor × ao
 *            写 writeBuffer；renderToScreen=true（composer 链最后一个 enabled pass）时写屏幕。
 *         自包含：uniforms（uniform 注册表实例）、全屏四边形（VB/IB/layout）、
 *         场景几何体 VB/IB/layout 均在 pass 内懒创建并缓存，不依赖 BgfxBackend 内部资源
 *         （避免 bgfx_backend ↔ postprocessing 包循环依赖，对齐 UnrealBloomPass 自包含模式）。
 *
 * @file[en] SSAOPass screen-space ambient occlusion (SSAO) post-processing pass
 * @brief[en] Screen-space ambient occlusion (SSAO) post-processing pass
 * @explain[en] Injected via the EffectComposer Pass chain (aligned with the UnrealBloomPass bloom style):
 *         let composer = EffectComposer(renderer)
 *         composer.addPass(RenderPass(scene, camera))
 *         composer.addPass(SSAOPass(scene, camera))
 *         composer.render()
 *         Inside render() (each frame serialized to the render thread via renderer.execBgfx):
 *         1. Normal pass (view SSAO_VIEW_ID_BASE+0): normal shader renders scene normals to a normal RT
 *         2. Depth pass (view +1): depth shader renders scene depth to a depth RT
 *         3. SSAO compute pass (view +2): full-screen quad samples normal/depth/noise + kernel, outputs occlusion
 *         4. blur pass (view +3): 5x5 average blur of the occlusion
 *         5. apply pass (view +4): samples readBuffer (scene) and the blur occlusion map, outputs sceneColor × ao
 *            to writeBuffer; writes to screen when renderToScreen=true (last enabled pass in the composer chain).
 *         Self-contained: uniforms (uniform registry instance), full-screen quad (VB/IB/layout),
 *         and scene geometry VB/IB/layout are lazily created and cached inside the pass, not depending on BgfxBackend internals
 *         (avoiding a bgfx_backend ↔ postprocessing package cycle, aligned with the UnrealBloomPass self-contained pattern).
 */
package sp_ssao

import three.utils.safe.IReleasable
import three.renderers.common.*
import three.renderers.postprocessing.ScenePass
import three.renderers.postprocessing.PostProcessingShaders
import three.renderers.preprocessing.PassUtils
import three.renderers.buffer.*
import three.renderers.geometry.*
import three.scene.objects.*
import three.core.time.*
import three.renderers.rendertarget.*
import three.core.event.*
import three.core.math.*
import three.scene.scenegraph.*
import three.renderers.cameras.*
import three.scene.entity.Mesh
import three.utils.memory.PtrArray
import three.utils.log.*
import three.utils.log.macros.*
import three.renderers.ThreeRenderer
import std.collection.*
import std.math.*
import std.random.*
import three.profiler.*
import three.profiler.macros.*

public class SSAOPass <: ScenePass {
    /** SSAO pass 用的 view ID 段约定：主渲染 view 0，阴影 view 64+，SSAO 从 160 起 */
    public static let SSAO_VIEW_ID_BASE: UInt16 = 160u16

    // ===== RT 句柄（懒创建，setSize 或首帧时初始化） =====
    /** 法线 RT（RGBA16F，法线编码 0.5+0.5 视图空间） */
    private var _normalFB: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID
    private var _normalTex: GfxTextureHandle = GfxTextureHandle.INVALID
    /** 法线 RT 的 depth attachment（D24，normal pass 深度测试用） */
    private var _normalDepthTex: GfxTextureHandle = GfxTextureHandle.INVALID
    /** 深度 RT（RGBA16F，depth shader 写 gl_FragCoord.z 到颜色） */
    private var _depthFB: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID
    private var _depthTex: GfxTextureHandle = GfxTextureHandle.INVALID
    /** 深度 RT 的 depth attachment（D24，depth pass 深度测试用） */
    private var _depthDepthTex: GfxTextureHandle = GfxTextureHandle.INVALID
    /** 预处理 pass 提供的共享法线纹理（存在时复用，跳过自渲染） */
    private var _sharedNormalTex: Option<GfxTextureHandle> = None
    /** 预处理 pass 提供的共享深度纹理（存在时复用，跳过自渲染） */
    private var _sharedDepthTex: Option<GfxTextureHandle> = None
    /** SSAO 遮蔽 RT（RGBA8，1-occlusion） */
    private var _ssaoFB: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID    
    private var _ssaoTex: GfxTextureHandle = GfxTextureHandle.INVALID
    /** blur 结果 RT（RGBA8） */
    private var _blurFB: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID
    private var _blurTex: GfxTextureHandle = GfxTextureHandle.INVALID
    /** 4x4 随机旋转噪声纹理（RGBA8） */
    private var _noiseTex: GfxTextureHandle = GfxTextureHandle.INVALID

    /** SSAO 采样半径（默认 8） */
    public var kernelRadius: Float64 = 8.0
    /** 最小遮蔽距离（避免近邻片元微小深度差伪影） */
    public var minDistance: Float64 = 0.005
    /** 最大遮蔽距离 */
    public var maxDistance: Float64 = 0.1

    /** 半球采样 kernel（32 个 vec4，xyz=向量 w=padding；bgfx vec3 数组需用 vec4+padding） */
    private var _kernel: Array<Float64> = Array<Float64>(128, { _ => 0.0 })

    /**
     * 构造：`new SSAOPass(scene, camera)`。
     */
    public init(scene: Scene, camera: Camera) {
        super(scene, camera)
        // 默认 needsSwap=true（Pass 基类默认），
        // 输出到 writeBuffer 后由 composer 交换，供后续 pass / 屏幕使用。
        this.needsSwap = true
        this._generateKernel()
        // 终结器兜底：GC 回收时自动执行 dispose()（函数值捕获 this，非 open 类构造器允许）
        this._finalizerFallback = Some({ => let _ = this.release() })
    }

    /** 设置 RT 尺寸（与渲染目标一致；composer.setSize 转发调用） */
    public override func setSize(width: Int64, height: Int64): Unit {
        if (width != this._width || height != this._height) {
            this._destroyRTs()
            super.setSize(width, height)
            @LogTrace(["ssao", "setSize=${width}x${height}"])
        }
    }

    // ===== kernel 生成 =====

    private func _generateKernel(): Unit {
        // 半球采样（z 正方向）+ 归一化 + 距离加权（近密远疏）
        for (i in 0..32) {
            var vx = 2.0 * this._rand() - 1.0
            var vy = 2.0 * this._rand() - 1.0
            var vz = this._rand()
            let len = sqrt(vx * vx + vy * vy + vz * vz)
            if (len > 0.000001) {
                vx = vx / len
                vy = vy / len
                vz = vz / len
            }
            let r = this._rand()
            vx = vx * r
            vy = vy * r
            vz = vz * r
            let scale = Float64(i) / 32.0
            let weight = 0.1 + 0.9 * (scale * scale)
            this._kernel[i * 4 + 0] = vx * weight
            this._kernel[i * 4 + 1] = vy * weight
            this._kernel[i * 4 + 2] = vz * weight
            this._kernel[i * 4 + 3] = 0.0
        }
        // 噪声旋转矩阵（4x4，由 _rand 在 _ensureRTs 中生成）
    }

    private func _rand(): Float64 {
        // 简单 LCG 伪随机（确定性，避免 std.random 状态问题）
        this._seed = (this._seed * 1103515245 + 12345) % 2147483648
        return Float64(this._seed) / 2147483648.0
    }
    private var _seed: Int64 = 123456789

    // ===== RT 创建/销毁 =====

    private func _ensureRTs(renderer: ThreeRenderer): Unit {
        if (this._width <= 0 || this._height <= 0) { return }
        if (this._normalTex.isValid) { return }

        // 法线 RT：RGBA16F + D24 depth attachment
        let normalTex = this.createColorRT(renderer, GfxTextureFormat.RGBA16F)
        this._normalTex = normalTex
        let normalDepthTex = this.createDepthRT(renderer)
        this._normalDepthTex = normalDepthTex
        this._normalFB = this.createFrameBufferWithDepth(renderer, normalTex, normalDepthTex)

        // 深度 RT：RGBA32F（存线性深度 viewZToOrthographicDepth，供 SSAO 直接采样；
        // 用全精度浮点避免 D24 硬件深度普通采样精度不足 + far 端非线性放大成条带）
        let depthTex = this.createColorRT(renderer, GfxTextureFormat.RGBA32F)
        this._depthTex = depthTex
        let depthDepthTex = this.createDepthRT(renderer)
        this._depthDepthTex = depthDepthTex
        this._depthFB = this.createFrameBufferWithDepth(renderer, depthTex, depthDepthTex)

        // SSAO 遮蔽 RT：RGBA16F（遮蔽值 0~1 连续，避免 RGBA8 仅 256 级量化 → 淡条纹 banding）
        let ssaoTex = this.createColorRT(renderer, GfxTextureFormat.RGBA16F)
        this._ssaoTex = ssaoTex
        this._ssaoFB = this.createFrameBuffer(renderer, ssaoTex)

        // blur RT：RGBA16F（与遮蔽 RT 同精度，避免 banding）
        let blurTex = this.createColorRT(renderer, GfxTextureFormat.RGBA16F)
        this._blurTex = blurTex
        this._blurFB = this.createFrameBuffer(renderer, blurTex)

        // 噪声纹理：4x4 RGBA8 随机旋转向量
        let noiseData = Array<UInt8>(4 * 4 * 4, { _ => 0u8 })
        for (i in 0..16) {
            noiseData[i * 4 + 0] = UInt8(this._rand() * 255.0)
            noiseData[i * 4 + 1] = UInt8(this._rand() * 255.0)
            noiseData[i * 4 + 2] = UInt8((this._rand() * 2.0 - 1.0) * 127.5 + 127.5)
            noiseData[i * 4 + 3] = 255u8
        }
        let noiseMem = PtrArray<UInt8>(4 * 4 * 4)
        PassUtils.writeUInt8Bytes(noiseMem, noiseData, Int64(noiseData.size))
        this._noiseTex = renderer.gfxBackend().createTexture2D(
            4u16, 4u16, false, 1u16,
            GfxTextureFormat.RGBA8,
            0u64,
            Some(noiseMem))

        @LogTrace(["ssao", "_ensureRTs done ${this._width}x${this._height}"])
    }

    private func _destroyRTs(): Unit {
        if (let Some(renderer) <- this._renderer) {
            this.destroyFrameBuffer(renderer, this._normalFB)
            this.destroyFrameBuffer(renderer, this._depthFB)
            this.destroyFrameBuffer(renderer, this._ssaoFB)
            this.destroyFrameBuffer(renderer, this._blurFB)
            this.destroyTexture(renderer, this._normalTex)
            this.destroyTexture(renderer, this._normalDepthTex)
            this.destroyTexture(renderer, this._depthTex)
            this.destroyTexture(renderer, this._depthDepthTex)
            this.destroyTexture(renderer, this._ssaoTex)
            this.destroyTexture(renderer, this._blurTex)
            this.destroyTexture(renderer, this._noiseTex)
            this._normalFB = GfxFrameBufferHandle.INVALID
            this._normalTex = GfxTextureHandle.INVALID
            this._normalDepthTex = GfxTextureHandle.INVALID
            this._depthFB = GfxFrameBufferHandle.INVALID
            this._depthTex = GfxTextureHandle.INVALID
            this._depthDepthTex = GfxTextureHandle.INVALID
            this._ssaoFB = GfxFrameBufferHandle.INVALID
            this._ssaoTex = GfxTextureHandle.INVALID
            this._blurFB = GfxFrameBufferHandle.INVALID
            this._blurTex = GfxTextureHandle.INVALID
            this._noiseTex = GfxTextureHandle.INVALID
        }
    }


    // ===== Pass.render 入口 =====

    /**
     * Pass.render 入口：执行 SSAO 链并输出遮蔽应用到场景。
     *
     * 流程：
     *   1. 法线 pass（view+0）→ 2. 深度 pass（view+1）→ 3. SSAO 计算（view+2）→ 4. blur（view+3）
     *   5. apply pass（view+4）：采样 readBuffer（场景）与 blur 遮蔽图，输出 sceneColor × ao
     *      写 writeBuffer；renderToScreen=true（composer 链最后一个 enabled pass）时写屏幕。
     *
     * 所有 bgfx 调用经 renderer.execBgfx 序列化到渲染线程（对齐 UnrealBloomPass.render）。
     * writeBuffer/readBuffer 是 @C struct，lambda 不能直接捕获，用 Box 包一层引用类型。
     */
    @Zone[sp_ssao.SSAOPass.render, name=sSAOPass]
    public override func render(
        renderer: ThreeRenderer,
        writeBuffer: GfxFrameBufferHandle,
        readBuffer: GfxFrameBufferHandle,
        deltaTime: Float64
    ): Unit {
        if (!this.enabled) { return }
        // 预编译输出阶段 program（ssaoapply）：在创建浮点 RT / 多视图渲染之前编译，
        // 规避 ANGLE/D3D11 在大量浮点 RT 绑定后再编译该 program 失败（空 info log）的问题。
        for (shaderName in ["ssaoblur", "ssaoapply"]) {
            if (let Some(sp) <- PostProcessingShaders.get(shaderName)) {
                sp.compile()
            }
        }
        this._renderer = Some(renderer)
        // 尺寸未设置时默认取渲染器尺寸（composer.setSize 会转发，但防御性兜底）
        this.ensureRenderSize(renderer)

        // 各渲染子方法通过 Pass 基类高阶 API（setViewport / setRenderTarget /
        // clearRenderTarget / bindTexture / getTexture / setUniform / submitQuad）
        // 调用 bgfx，这些高阶 API 自身走 renderer.execBgfx 序列化到渲染线程，
        // 故不再外层包裹 renderer.execBgfx（避免嵌套死锁）。
        this._ensureRTs(renderer)
        if (!this._normalFB.isValid) { @LogTrace(["ssao", "render: _ensureRTs failed, normalFB invalid"]); return }

        let baseView = SSAOPass.SSAO_VIEW_ID_BASE

        // ===== 1. 法线 pass（view+0）：优先复用预处理 pass 已采集的场景法线 =====
        this._sharedNormalTex = this.tryGetSharedPrePassTexture(renderer, "s_sceneNormals")
        if (this._sharedNormalTex.isNone()) {
            this.renderSceneNormals(renderer, baseView, this._normalFB, tag: "ssao")
        }
        // ===== 2. 深度 pass（view+1）：优先复用预处理 pass 已采集的归一化线性深度 =====
        this._sharedDepthTex = this.tryGetSharedSceneDepth(renderer)
        if (this._sharedDepthTex.isNone()) {
            this.renderSceneDepth(renderer, UInt16(UInt16(baseView) + 1u16), this._depthFB,
                shaderName: "ssaodepth", tag: "ssao")
        }
        // ===== 3. SSAO 计算 pass（view+2）：全屏四边形采样法线/深度/噪声 =====
        this._renderSSAOCalc(renderer, this._camera, baseView)
        // ===== 4. blur pass（view+3）：5x5 平均模糊遮蔽 =====
        this._renderBlur(renderer, this._camera, baseView)
        // ===== 5. apply pass（view+4）：sceneColor × ao 写 writeBuffer/屏幕 =====
        this._renderApply(renderer, readBuffer, writeBuffer)
        @LogTrace(["ssao", "render: 5-pass chain done"])
    }

    /**
     * apply pass：采样 readBuffer（场景颜色）与 blur 遮蔽图（ao），输出 sceneColor × ao。
     * 对应输出阶段（copyMaterial：blur 遮蔽图混入 readBuffer 场景）。
     *
     * renderToScreen=true（最后一个 enabled pass）时目标为 swap chain（无效 FB handle），
     * 并显式 bgfx_frame 上屏（SSAO 链自身不调 renderer.render，不会经 finishRender 触发 frame）。
     */
    private func _renderApply(renderer: ThreeRenderer, readBuffer: GfxFrameBufferHandle, writeBuffer: GfxFrameBufferHandle): Unit {
        let viewId = UInt16(UInt16(SSAOPass.SSAO_VIEW_ID_BASE) + 4u16)
        if (this.renderToScreen) {
            this.setRenderTarget(renderer, viewId, GfxFrameBufferHandle.INVALID)
        } else {
            this.setRenderTarget(renderer, viewId, writeBuffer)
        }
        this.setViewport(renderer, viewId, 0u16, 0u16, UInt16(this._width), UInt16(this._height))
        this.clearRenderTarget(renderer, viewId, GfxClearFlag.COLOR, 0x00000000u32)

        let applyProgOpt = PostProcessingShaders.get("ssaoapply")
        if (let Some(applySp) <- applyProgOpt) {
            if (!applySp.gfxProgramHandle.isValid) {
                applySp.compile()
            }
            let applyProg = applySp.gfxProgramHandle
            if (!applyProg.isValid) { @LogTrace(["ssao", "apply: ssaaoapply program compile FAILED"]); return }
            @LogTrace(["ssao", "apply: prog idx=${applyProg.idx} renderToScreen=${this.renderToScreen}"])

            // 场景颜色 = readBuffer 的 color attachment 0（composer 的 RGBA16F/8 RT）
            let sceneTex = this.getTexture(renderer, readBuffer, 0u8)
            @LogTrace(["ssao", "apply: readBuffer=${readBuffer.idx} sceneTex=${sceneTex.idx} blurTex=${this._blurTex.idx}"])
            let uScene = this._cachedUniform("tDiffuse", GfxUniformType.Sampler)
            this.bindTexture(renderer, 0u8, uScene, sceneTex, 0u32)
            let uAO = this._cachedUniform("tAO", GfxUniformType.Sampler)
            this.bindTexture(renderer, 1u8, uAO, this._blurTex, 0u32)

            this.submitQuad(viewId, applyProg)
            // 不在此调 bgfx_frame：frame 统一由 EffectComposer.render 末尾触发
            // （bgfx_frame 是双缓冲交换，每帧仅一次；pass 只负责 submit）
        } else {
            @LogTrace(["ssao", "apply: ssaaoapply shader NOT REGISTERED in PostProcessingShaders"])
        }
    }

    /**
     * SSAO 计算 pass：全屏四边形采样法线/深度/噪声纹理，输出 1-occlusion。
     */
    private func _renderSSAOCalc(renderer: ThreeRenderer, camera: Camera, baseView: UInt16): Unit {
        let viewId = UInt16(UInt16(baseView) + 2u16)
        this.setViewport(renderer, viewId, 0u16, 0u16, UInt16(this._width), UInt16(this._height))
        this.setRenderTarget(renderer, viewId, this._ssaoFB)
        this.clearRenderTarget(renderer, viewId, GfxClearFlag.COLOR, 0x00000000u32)

        let ssaoProgOpt = PostProcessingShaders.get("ssao")
        if (let Some(ssaoSp) <- ssaoProgOpt) {
            if (!ssaoSp.gfxProgramHandle.isValid) {
                ssaoSp.compile()
            }
            let ssaoProg = ssaoSp.gfxProgramHandle
            if (!ssaoProg.isValid) { @LogTrace(["ssao", "ssao prog compile failed"]); return }
            @LogTrace(["ssao", "ssaoCalc: prog idx=${ssaoProg.idx} normalTex=${this._normalTex.idx} depthTex=${this._depthTex.idx} noiseTex=${this._noiseTex.idx}"])

            // 采样器：stage 0=法线, 1=深度, 2=噪声（优先用预处理共享产物）
            let normalTex = if (let Some(t) <- this._sharedNormalTex) { t } else { this._normalTex }
            let depthTex = if (let Some(t) <- this._sharedDepthTex) { t } else { this._depthTex }
            let uNormal = this._cachedUniform("tNormal", GfxUniformType.Sampler)
            this.bindTexture(renderer, 0u8, uNormal, normalTex, 0u32)
            let uDepth = this._cachedUniform("tDepth", GfxUniformType.Sampler)
            this.bindTexture(renderer, 1u8, uDepth, depthTex, 0u32)
            let uNoise = this._cachedUniform("tNoise", GfxUniformType.Sampler)
            this.bindTexture(renderer, 2u8, uNoise, this._noiseTex, 0u32)

            // kernel 数组 uniform（32 个 vec4）
            let uKernel = this._cachedUniform("u_kernel", GfxUniformType.Vec4, num: 32u16)
            let kernelMem = this._uploadMem(4, UInt32(128 * 4))
            PassUtils.writeFloats(kernelMem, this._kernel, 128)
            this.setUniform(renderer, uKernel, kernelMem, num: 32u16)

            // resolution
            let uRes = this._cachedUniform("u_resolution", GfxUniformType.Vec4)
            let resMem = this._uploadMem(5, 16u32)
            PassUtils.writeFloats(resMem, [Float64(this._width), Float64(this._height), 0.0, 0.0], 4)
            this.setUniform(renderer, uRes, resMem)

            // cameraNear/Far
            let uNearFarC = this._cachedUniform("u_cameraNearFar", GfxUniformType.Vec4)
            let nfMemC = this._uploadMem(6, 16u32)
            PassUtils.writeFloats(nfMemC, [camera.near, camera.far, 0.0, 0.0], 4)
            this.setUniform(renderer, uNearFarC, nfMemC)

            // projection / inverse projection
            let uProj = this._cachedUniform("u_projMatrix", GfxUniformType.Mat4)
            let projMem = this._uploadMem(7, 64u32)
            PassUtils.writeFloats(projMem, camera.projectionMatrix.elements, 16)
            this.setUniform(renderer, uProj, projMem)

            let invProj = camera.projectionMatrix.clone().invert()
            let uInvProj = this._cachedUniform("u_invProjMatrix", GfxUniformType.Mat4)
            let invMem = this._uploadMem(8, 64u32)
            PassUtils.writeFloats(invMem, invProj.elements, 16)
            this.setUniform(renderer, uInvProj, invMem)

            // ssaoParams: x=kernelRadius, y=minDistance, z=maxDistance
            let uParams = this._cachedUniform("u_ssaoParams", GfxUniformType.Vec4)
            let pMem = this._uploadMem(9, 16u32)
            PassUtils.writeFloats(pMem, [this.kernelRadius, this.minDistance, this.maxDistance, 0.0], 4)
            this.setUniform(renderer, uParams, pMem)

            // 全屏四边形 submit
            this.submitQuad(viewId, ssaoProg)
        } else {
            @LogTrace(["ssao", "ssao shader not registered"])
        }
    }

    /**
     * blur pass：SSAOBlurShader 5x5 平均模糊遮蔽。
     */
    private func _renderBlur(renderer: ThreeRenderer, camera: Camera, baseView: UInt16): Unit {
        let viewId = UInt16(UInt16(baseView) + 3u16)
        this.setViewport(renderer, viewId, 0u16, 0u16, UInt16(this._width), UInt16(this._height))
        this.setRenderTarget(renderer, viewId, this._blurFB)
        this.clearRenderTarget(renderer, viewId, GfxClearFlag.COLOR, 0x00000000u32)

        let blurProgOpt = PostProcessingShaders.get("ssaoblur")
        if (let Some(blurSp) <- blurProgOpt) {
            if (!blurSp.gfxProgramHandle.isValid) {
                blurSp.compile()
            }
            let blurProg = blurSp.gfxProgramHandle
            if (!blurProg.isValid) { @LogTrace(["ssao", "blur: ssaoblur program compile FAILED"]); return }
            @LogTrace(["ssao", "blur: prog idx=${blurProg.idx} ssaoTex=${this._ssaoTex.idx}"])

            let uDiff = this._cachedUniform("tDiffuse", GfxUniformType.Sampler)
            this.bindTexture(renderer, 0u8, uDiff, this._ssaoTex, 0u32)

            let uRes = this._cachedUniform("u_resolution", GfxUniformType.Vec4)
            let resMem = this._uploadMem(10, 16u32)
            PassUtils.writeFloats(resMem, [Float64(this._width), Float64(this._height), 0.0, 0.0], 4)
            this.setUniform(renderer, uRes, resMem)

            this.submitQuad(viewId, blurProg)
        } else {
            @LogTrace(["ssao", "blur: ssaoblur shader NOT REGISTERED in PostProcessingShaders"])
        }
    }

    /** 销毁全部 GPU 资源（composer.dispose 或 renderer.shutdown 调用） */
    public override func release(): Bool {
        this._destroyRTs()
        // 全屏 quad 由 EffectComposer 持单例统一管理，不在此 dispose；
        // 场景几何体缓存与本 pass uniform 缓存由基类统一释放。
        return super.release()
    }
}
