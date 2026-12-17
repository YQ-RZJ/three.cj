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
 * @file[zh-cn] BgfxOutputPass 输出 pass
 * @brief[zh-cn] 输出 pass —— 色调映射 + sRGB 色彩空间转换，pass 链最后一个上屏 pass
 * @explain[zh-cn] 用 OutputShader（含 7 种内置 ToneMapping + CustomToneMapping + SRGB_TRANSFER）做色调映射 + sRGB 转换。
 *         toneMapping/exposure/sRGB 三个参数由用户显式传（ThreeRenderer 未暴露这些字段）。
 *         needsSwap=true（默认，作为最后一个 pass 时 composer 自动 renderToScreen=true）；
 *         renderToScreen=true 时调 bgfx_frame 上屏。
 *         渲染差异：material.defines 由 compileBgfxWithDefines 传 #define 字符串实现；
 *         OutputShader 内联 7 种 ToneMapping 函数体 + sqrt 近似 sRGB OETF（pow(x, 1/2.2)）。
 *
 * @file[en] BgfxOutputPass output pass
 * @brief[en] Output pass - tone mapping + sRGB color space conversion, the final on-screen pass of the chain
 * @explain[en] Uses OutputShader (with 7 ToneMapping variants + SRGB_TRANSFER) for tone mapping + sRGB conversion.
 *         The toneMapping/exposure/sRGB parameters are passed explicitly by the user (ThreeRenderer does not expose these fields).
 *         needsSwap=true (default; as the last pass the composer automatically sets renderToScreen=true);
 *         when renderToScreen=true, bgfx_frame is called to present.
 *         renderers differences: material.defines is implemented via compileBgfxWithDefines with #define strings;
 *         OutputShader inlines 7 ToneMapping function bodies plus a sqrt approximation of the sRGB OETF (pow(x, 1/2.2)).
 *
 * @package three.renderers.postprocessing
 */
package three.renderers.postprocessing

import three.renderers._gfx.*
import three.utils.safe.IReleasable
import three.renderers.ThreeRenderer
import three.utils.constants.*
import three.core.math.*
import three.utils.log.*
import three.utils.log.macros.*
import three.utils.memory.AutoFreePtr
import std.collection.*
import three.profiler.*
import three.profiler.macros.*

/**
 * @brief[zh-cn] 输出 pass
 * @explain[zh-cn] 色调映射 + sRGB 色彩空间转换，通常放 pass 链尾部。
 *
 * @brief[en] Output pass
 * @explain[en] Tone mapping + sRGB color space conversion, usually placed at the end of the pass chain.
 */
public class OutputPass <: Pass & IReleasable {
    /**
     * @brief[zh-cn] 色调映射模式（对照 constants.cj：NoToneMapping=0 ... NeutralToneMapping=7），默认 ACESFilmicToneMapping（=4）
     *
     * @brief[en] Tone mapping mode (see constants.cj: NoToneMapping=0 ... NeutralToneMapping=7), default ACESFilmicToneMapping (=4)
     */
    public var toneMapping: Int64 = ACESFilmicToneMapping

    /**
     * @brief[zh-cn] 色调映射曝光，默认 1.0
     *
     * @brief[en] Tone mapping exposure, default 1.0
     */
    public var exposure: Float64 = 1.0

    /**
     * @brief[zh-cn] 是否做 sRGB OETF 转换（线性 → sRGB），默认 true（上屏前转 sRGB）
     *
     * @brief[en] Whether to perform sRGB OETF conversion (linear → sRGB), default true (convert to sRGB before presenting)
     */
    public var sRGB: Bool = true

    /**
     * @brief[zh-cn] 自定义色调映射参数（仅 toneMapping==CustomToneMapping 生效）
     * @explain[zh-cn] x=曝光、y=对比度、z=饱和度、w=伽马。作为 uniform 上传，改动无需重编译。
     *
     * @brief[en] Custom tone mapping params (only effective when toneMapping==CustomToneMapping)
     * @explain[en] x=exposure, y=contrast, z=saturation, w=gamma. Uploaded as a uniform, changes require no recompile.
     */
    public var customToneParams: Vector4 = Vector4(1.0, 1.0, 1.0, 1.0)

    /**
     * view id（250，高于全部上游后处理 pass 如 RenderTransitionPass 234..236 / BloomPass 237..239，
     * 保证单帧按 viewId 升序执行时 OutputPass 总在所有上游 pass 之后执行）。
     */
    private static let _viewId: UInt16 = 250u16

    /**
     * 已编译 program handle 缓存。
     */
    private var _prog: Option<GfxProgramHandle> = None

    /**
     * 上次编译用的参数（参数变需重编译）。
     */
    private var _lastToneMapping: Int64 = -1
    private var _lastSRGB: Bool = false

    /**
     * 诊断日志节流计数（render 调用次数）。
     */
    @LogAssist[debug]
    private var _debugRenderCount: Int64 = 0

    /**
     * @brief[zh-cn] 构造 OutputPass
     * @param[zh-cn] toneMapping 色调映射模式（默认 ACESFilmicToneMapping=4）
     * @param[zh-cn] exposure 曝光（默认 1.0）
     * @param[zh-cn] sRGB 是否做 sRGB 转换（默认 true）
     * @explain[zh-cn] 全屏 quad 由 EffectComposer 持单例并经 setQuad 注入（基类 quad 字段）。
     *
     * @brief[en] Constructs OutputPass
     * @param[en] toneMapping Tone mapping mode (default ACESFilmicToneMapping=4)
     * @param[en] exposure Exposure (default 1.0)
     * @param[en] sRGB Whether to perform sRGB conversion (default true)
     * @explain[en] The full-screen quad is held as a singleton by EffectComposer and injected via setQuad (base class quad field).
     */
    public init(toneMapping!: Int64 = ACESFilmicToneMapping, exposure!: Float64 = 1.0, sRGB!: Bool = true) {
        super()
        this.toneMapping = toneMapping
        this.exposure = exposure
        this.sRGB = sRGB
        // OutputPass 默认 needsSwap=true（作为链尾 pass 时 composer 设 renderToScreen=true）
        this.needsSwap = true
        // 终结器兜底：GC 回收时自动执行 dispose()（函数值捕获 this，非 open 类构造器允许）
        this._finalizerFallback = Some({ => let _ = this.release() })
    }

    /**
     * 按 toneMapping/sRGB 编译 OutputShader（带 #define）。
     */
    private func _compile(): Option<GfxProgramHandle> {
        // 后处理 shader 已迁移到 postprocessing 内部注册表 PostProcessingShaders
        if (let Some(sp) <- PostProcessingShaders.get("output")) {
            // 选 ToneMapping #define 名（对照 OutputShader 的 #ifdef 链）。
            // 注意：不能用 match 的 case 常量形式——这些模式名是 `let` 声明的运行期值，
            // case 里会被当作模式变量绑定（恒命中第一个分支），须用 if/else 比较。
            var toneDefine: String = ""
            if (this.toneMapping == LinearToneMapping) {
                toneDefine = "TONE_LINEAR"
            } else if (this.toneMapping == ReinhardToneMapping) {
                toneDefine = "TONE_REINHARD"
            } else if (this.toneMapping == CineonToneMapping) {
                toneDefine = "TONE_CINEON"
            } else if (this.toneMapping == ACESFilmicToneMapping) {
                toneDefine = "TONE_ACES_FILMIC"
            } else if (this.toneMapping == AgXToneMapping) {
                toneDefine = "TONE_AGX"
            } else if (this.toneMapping == NeutralToneMapping) {
                toneDefine = "TONE_NEUTRAL"
            } else if (this.toneMapping == CustomToneMapping) {
                toneDefine = "TONE_CUSTOM"
            } else if (this.toneMapping == NoToneMapping) {
                toneDefine = ""              // 无色调映射
            } else {
                toneDefine = ""
            }
            // 收集 #define 列表
            let defineStrs = ArrayList<String>()
            if (toneDefine.size > 0) {
                defineStrs.add(toneDefine + "=1")
            }
            if (this.sRGB) {
                defineStrs.add("SRGB_TRANSFER=1")
            }
            if (defineStrs.size == 0) {
                // 无 #define：直接编译（NoToneMapping + 非 sRGB）
                sp.compile()
            } else {
                sp.compile(extraDefines: defineStrs.toArray())
            }
            // 编译失败回退：着色器变体不可用时不保留无效句柄，退回 NoToneMapping（仅保留 sRGB 分支）并记录日志
            if (!sp.gfxProgramHandle.isValid && toneDefine.size > 0) {
                @LogWarn(["output", "tone mapping variant '${toneDefine}' compile failed, fallback to NoToneMapping"])
                let fallbackDefs = ArrayList<String>()
                if (this.sRGB) {
                    fallbackDefs.add("SRGB_TRANSFER=1")
                }
                if (fallbackDefs.size == 0) {
                    sp.compile()
                } else {
                    sp.compile(extraDefines: fallbackDefs.toArray())
                }
            }
            // 记录本次已尝试的变体（即使回退成功也不再逐帧重试失败变体）
            this._lastToneMapping = this.toneMapping
            this._lastSRGB = this.sRGB
            // 诊断日志（常驻）：记录 OutputPass 编译参数/defines 与最终 program 句柄。
            @LogAssist[debug](
            var defLog = ""
            for (i in 0..defineStrs.size) {
                if (i > 0) { defLog += ";" }
                defLog += defineStrs[i]
            }
            @LogDebug(["output", "compile toneMapping=${this.toneMapping} toneDefine=${toneDefine} sRGB=${this.sRGB} defs=[${defLog}] progValid=${sp.gfxProgramHandle.isValid} progIdx=${sp.gfxProgramHandle.idx}"])
            )
            return Some(sp.gfxProgramHandle)
        } else {
            return None
        }
    }

    /**
     * 执行输出 pass：色调映射 + sRGB 转换上屏。
     *
     * @param renderer 渲染器
     * @param writeBuffer 写 buffer（renderToScreen=false 时写这里）
     * @param readBuffer 读 buffer（待转换的线性 HDR 颜色）
     * @param deltaTime 帧间隔
     */
    @Zone[three.renderers.postprocessing.OutputPass.render, name=outputPass]
    public override func render(
        renderer: ThreeRenderer,
        writeBuffer: GfxFrameBufferHandle,
        readBuffer: GfxFrameBufferHandle,
        deltaTime: Float64
    ): Unit {
        // 参数变则重编译
        if (this._prog.isNone() || this.toneMapping != this._lastToneMapping || this.sRGB != this._lastSRGB) {
            this._prog = this._compile()
        }
        if (let Some(prog) <- this._prog) {
            if (!prog.isValid) { return }
            let viewId = OutputPass._viewId
            let w = UInt16(renderer.width)
            let h = UInt16(renderer.height)
            let rt = this.renderToScreen
            let exp = this.exposure
            // 视口
            this.setViewport(renderer, viewId, 0u16, 0u16, w, h)
            // renderToScreen=true 时写 swap chain，否则写 writeBuffer
            let targetFB = if (rt) { GfxFrameBufferHandle.INVALID } else { writeBuffer }
            this.setRenderTarget(renderer, viewId, targetFB)
            this.clearRenderTarget(renderer, viewId, GfxClearFlag.COLOR, 0x00000000u32, depth: 1.0f32, stencil: 0u8)

            // 绑 readBuffer color 0 到 tDiffuse sampler（stage 0）
            // 句柄经 _cachedUniform 跨帧复用（避免每帧 createUniform 加锁 + 字符串哈希）
            let uTex = this._cachedUniform("tDiffuse", GfxUniformType.Sampler)
            let readTex = this.getTexture(renderer, readBuffer, 0u8)
            this.bindTexture(renderer, 0u8, uTex, readTex, 0u32)

            // toneMappingExposure uniform
            // 句柄经 _cachedUniform 跨帧复用，标量走槽位 0 复用上传缓冲
            let uExp = this._cachedUniform("u_toneMappingExposure", GfxUniformType.Vec4)
            this._setScalarUniform(renderer, uExp, 0, exp)

            // 自定义色调映射参数（仅 TONE_CUSTOM 变体声明该 uniform）
            if (this.toneMapping == CustomToneMapping) {
                let uCustom = this._cachedUniform("u_customToneParams", GfxUniformType.Vec4)
                let cp = this.customToneParams
                this._setVec4Uniform(renderer, uCustom, 0, cp.x, cp.y, cp.z, cp.w)
            }

            @LogAssist[debug](
            this._debugRenderCount += 1
            if (this._debugRenderCount <= 2 || this._debugRenderCount % 300 == 0) {
                @LogDebug(["output", "render #${this._debugRenderCount} toneMapping=${this.toneMapping} exposure=${exp} sRGB=${this.sRGB} renderToScreen=${rt} readBuffer.idx=${readBuffer.idx} writeBuffer.idx=${writeBuffer.idx} targetFB.idx=${targetFB.idx} readTex.idx=${readTex.idx} prog.idx=${prog.idx} size=${w}x${h} viewId=${viewId}"])
            }
            )
            this.submitQuad(viewId, prog)
            // 不在此调 present：frame 统一由 EffectComposer.render 末尾触发
        }
    }

    /**
     * @brief[zh-cn] 释放 OutputPass 占用的 GPU 资源
     * @explain[zh-cn] shader 为全局缓存不 dispose；quad 由 caller 管理。
     *
     * @brief[en] Releases the GPU resources held by OutputPass
     * @explain[en] Shaders are globally cached and not disposed; the quad is managed by the caller.
     */
    public override func release(): Bool {
        this._prog = None
        this._disposePassUniforms()
        return true
    }
}
