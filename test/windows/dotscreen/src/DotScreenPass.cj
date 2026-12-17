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
 * @file[zh-cn] BgfxDotScreenPass 点阵屏后处理 pass
 * @brief[zh-cn] 点阵屏后处理 pass —— 把画面转换为旋转点阵网点效果（halftone-like）
 * @explain[zh-cn] 算法（逐行移植，非简化）：
 *         1. pattern() 旋转点阵生成：
 *            s = sin(angle); c = cos(angle)
 *            tex = vUv * tSize - center
 *            point = vec2(c * tex.x - s * tex.y, s * tex.x + c * tex.y) * scale
 *            return (sin(point.x) * sin(point.y)) * 4.0
 *         2. color = texture2D(tDiffuse, vUv)
 *         3. average = (color.r + color.g + color.b) / 3.0   // 亮度平均
 *         4. gl_FragColor = vec4(vec3(average * 10.0 - 5.0 + pattern()), color.a)
 *            ↑ average*10-5 把 [0,1] 亮度映射到 [-5,5]，
 *              pattern() 返回 [-4,4]，二者之和落在 [-9,9]，
 *              vec3(scalar) 构造灰度 → 最终 RT clamping 到 [0,1]
 *         流程：单遍全屏 pass：readBuffer.color0 → tDiffuse → 点阵处理 → writeBuffer（或屏幕）；
 *         uniforms.center/angle/scale 可运行时修改；u_tSize 每帧设为 readBuffer 尺寸。
 *         渲染差异：复用 PostProcessingShaders.get("dot_screen") shader program + 共享 FullScreenQuad submit；
 *         bgfx uniform 最小单位 vec4，故用 u_center/u_tSize(vec4: xy=值)、u_angle/u_scale(vec4: x=值)；
 *         view id 用 DOTSCREEN_VIEW_ID_BASE=251（排在 OutputPass=250 之后执行）。
 *
 * @file[en] BgfxDotScreenPass dot screen post-processing pass
 * @brief[en] Dot screen post-processing pass - converts the image into a rotated dot-screen halftone effect
 * @explain[en] Algorithm (line-by-line port, not simplified):
 *         1. pattern() rotated dot grid generation:
 *            s = sin(angle); c = cos(angle)
 *            tex = vUv * tSize - center
 *            point = vec2(c * tex.x - s * tex.y, s * tex.x + c * tex.y) * scale
 *            return (sin(point.x) * sin(point.y)) * 4.0
 *         2. color = texture2D(tDiffuse, vUv)
 *         3. average = (color.r + color.g + color.b) / 3.0   // luminance average
 *         4. gl_FragColor = vec4(vec3(average * 10.0 - 5.0 + pattern()), color.a)
 *            ↑ average*10-5 maps [0,1] luminance to [-5,5],
 *              pattern() returns [-4,4], their sum lies in [-9,9],
 *              vec3(scalar) builds grayscale → final RT clamps to [0,1]
 *         Flow: a single-pass full-screen pass: readBuffer.color0 → tDiffuse → dot processing → writeBuffer
 *         (or screen); the center/angle/scale uniforms can be changed at runtime; u_tSize is set to the
 *         readBuffer size each frame.
 *         renderers differences: reuses the PostProcessingShaders.get("dot_screen") shader program with the
 *         shared FullScreenQuad submit; bgfx uniforms have a minimum unit of vec4, so u_center/u_tSize
 *         (vec4: xy=value), u_angle/u_scale (vec4: x=value) are used; the view id uses
 *         DOTSCREEN_VIEW_ID_BASE=251 (executes after OutputPass viewId=250).
 *
 * @package dotscreen
 */

package dotscreen

import three.renderers.common.*
import three.renderers.postprocessing.Pass
import three.renderers.postprocessing.PostProcessingShaders
import three.utils.safe.IReleasable
import three.renderers.ThreeRenderer
import three.renderers.IUniformRegistry
import three.core.math.Vector2
import three.utils.log.*
import three.utils.log.macros.*
import three.profiler.*
import three.profiler.macros.*

/**
 * @brief[zh-cn] 点阵屏后处理 pass
 * @explain[zh-cn] 单遍全屏 pass，无内部 ping-pong RT（纯像素处理）。
 *
 * @brief[en] Dot screen post-processing pass
 * @explain[en] A single-pass full-screen pass with no internal ping-pong RT (pure pixel processing).
 */
public class DotScreenPass <: Pass & IReleasable {
    /**
     * @brief[zh-cn] 点阵中心（UV 空间，0~1），默认 (0.5, 0.5)
     *
     * @brief[en] Dot grid center (UV space, 0~1), default (0.5, 0.5)
     */
    public var center: Vector2

    /**
     * @brief[zh-cn] 点阵旋转角度（弧度），默认 1.57 ≈ π/2
     *
     * @brief[en] Dot grid rotation angle (radians), default 1.57 ≈ π/2
     */
    public var angle: Float64

    /**
     * @brief[zh-cn] 点阵密度系数（值越大点越小），默认 1.0
     *
     * @brief[en] Dot grid density factor (larger value = smaller dots), default 1.0
     */
    public var scale: Float64

    /**
     * 分配给本 pass 的 bgfx view ID 段。
     *   +0: dot_screen pass（点阵网点处理）
     * bgfx 按 viewId 升序执行（与 pass 链 addPass 顺序无关）：点阵算法属于显示空间后处理，
     * 必须在 OutputPass（viewId=250，完成色调映射+sRGB 编码）之后执行，故取 251
     * （紧邻 OutputPass 的 250，且避让 226 等既有硬编码段）。
     */
    public static let DOTSCREEN_VIEW_ID_BASE: UInt16 = 251u16

    /**
     * dot_screen shader 是否已编译。
     */
    private var _dotScreenCompiled: Bool = false

    /**
     * dot_screen program handle 缓存。
     */
    private var _dotScreenProg: Option<GfxProgramHandle> = None

    /**
     * uniform 注册表缓存（避免每帧创建新注册表泄漏后端句柄）。
     */
    private var _uniforms: Option<IUniformRegistry> = None

    /**
     * 诊断日志节流计数（render 调用次数）。
     */
    private var _debugPassCount: Int64 = 0

    /**
     * @brief[zh-cn] 构造 DotScreenPass
     * @param[zh-cn] center 点阵中心（默认 (0.5, 0.5)）
     * @param[zh-cn] angle 点阵旋转角度（默认 1.57 ≈ π/2）
     * @param[zh-cn] scale 点阵密度（默认 1.0）
     * @explain[zh-cn] 中心默认取画面中央 (0.5, 0.5) 更直观。
     *
     * @brief[en] Constructs DotScreenPass
     * @param[en] center Dot grid center (default (0.5, 0.5))
     * @param[en] angle Dot grid rotation angle (default 1.57 ≈ π/2)
     * @param[en] scale Dot grid density (default 1.0)
     * @explain[en] The center defaults to the middle of the screen (0.5, 0.5) for a more intuitive result.
     */
    public init(center!: Vector2 = Vector2(0.5, 0.5), angle!: Float64 = 1.57, scale!: Float64 = 1.0) {
        super()
        this.center = center
        this.angle = angle
        this.scale = scale
        // needsSwap=true（pass 后 composer 交换 buffer）
        this.needsSwap = true
        @LogTrace(["dotscreen", "DotScreenPass constructed: center=(" +
                      center.x.toString() + "," + center.y.toString() +
                      ") angle=" + angle.toString() +
                      " scale=" + scale.toString()])
        // 终结器兜底：GC 回收时自动执行 dispose()（函数值捕获 this，非 open 类构造器允许）
        this._finalizerFallback = Some({ => let _ = this.release() })
    }

    /**
     * @brief[zh-cn] 设置 pass 尺寸
     * @explain[zh-cn] DotScreenPass 无内部 RT，尺寸仅用于视口记录。
     *
     * @brief[en] Sets the pass size
     * @explain[en] DotScreenPass has no internal RT; the size is only used for viewport recording.
     */
    public override func setSize(width: Int64, height: Int64): Unit {
        // DotScreenPass 无内部 RT，无需重建资源
        @LogTrace(["dotscreen", "setSize: " + width.toString() + "x" + height.toString() +
                      " (no internal RT)"])
    }

    /**
     * 编译 dot_screen shader。
     */
    private func _compileDotScreen(): Option<GfxProgramHandle> {
        if (let Some(sp) <- PostProcessingShaders.get("dot_screen")) {
            if (!this._dotScreenCompiled) {
                sp.compile()
                this._dotScreenProg = Some(sp.gfxProgramHandle)
                this._dotScreenCompiled = true
                @LogTrace(["dotscreen", "dot_screen shader compiled: prog.idx=" +
                              sp.gfxProgramHandle.idx.toString()])
            }
            return this._dotScreenProg
        } else {
            @LogTrace(["dotscreen", "dot_screen shader not registered"])
            return None
        }
    }

    /**
     * @brief[zh-cn] 执行 dot screen pass
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] writeBuffer 写 buffer（本 pass 的输出目标）
     * @param[zh-cn] readBuffer 读 buffer（上一 pass 结果，绑到 tDiffuse）
     * @param[zh-cn] deltaTime 帧间隔
     * @explain[zh-cn] 流程：1. 绑定 tDiffuse = readBuffer.color0（stage 0）；
     *         2. 设置 u_center / u_angle / u_scale / u_tSize uniforms
     *            （u_tSize = readBuffer.width, readBuffer.height）；
     *         3. 全屏 quad submit（覆盖写 state）。
     *
     * @brief[en] Executes the dot screen pass
     * @param[en] renderer Renderer
     * @param[en] writeBuffer Write buffer (output target of this pass)
     * @param[en] readBuffer Read buffer (previous pass result, bound to tDiffuse)
     * @param[en] deltaTime Frame delta time
     * @explain[en] Flow: 1. binds tDiffuse = readBuffer.color0 (stage 0);
     *         2. sets the u_center / u_angle / u_scale / u_tSize uniforms
     *            (u_tSize = readBuffer.width, readBuffer.height);
     *         3. submits the full-screen quad (overwrite state).
     */
    @Zone[dotscreen.DotScreenPass.render, name=dotScreenPass]
    public override func render(
        renderer: ThreeRenderer,
        writeBuffer: GfxFrameBufferHandle,
        readBuffer: GfxFrameBufferHandle,
        deltaTime: Float64
    ): Unit {
        let viewId = UInt16(DotScreenPass.DOTSCREEN_VIEW_ID_BASE + 0u16)

        // 视口 = 渲染器尺寸（全屏 pass）
        let w = UInt16(renderer.width)
        let h = UInt16(renderer.height)
        this.setViewport(renderer, viewId, 0u16, 0u16, w, h)

        // renderToScreen=true 时写 swap chain（无效 FB handle），否则写 writeBuffer
        if (this.renderToScreen) {
            this.setRenderTarget(renderer, viewId, GfxFrameBufferHandle.INVALID)
        } else {
            this.setRenderTarget(renderer, viewId, writeBuffer)
        }
        this.clearRenderTarget(renderer, viewId, GfxClearFlag.COLOR, 0x00000000u32, depth: 1.0f32, stencil: 0u8)

        if (let Some(prog) <- this._compileDotScreen()) {
            if (!prog.isValid) {
                @LogTrace(["dotscreen", "dot_screen prog invalid, skip"])
                return
            }

            // 缓存的 uniform 注册表（避免每帧创建新注册表泄漏后端句柄）
            let uniforms = if (let Some(u) <- this._uniforms) {
                u
            } else {
                let u = this._passUniforms()
                this._uniforms = Some(u)
                u
            }

            // stage 0 = tDiffuse（readBuffer 的 color 0）
            let uDiffuse = uniforms.createUniform("tDiffuse", GfxUniformType.Sampler)
            let diffuseTex = this.getTexture(renderer, readBuffer, 0u8)
            this.bindTexture(renderer, 0u8, uDiffuse, diffuseTex, 0u32)

            // 复用上传缓冲（原实现每帧新建 4 个原生缓冲 + 4 个数组字面量），
            // 每个 uniform 独占一个槽位，避免同一帧内后写覆盖先写而尚未提交的数据。
            let uCenter = uniforms.createUniform("u_center", GfxUniformType.Vec4)
            this._setVec2Uniform(renderer, uCenter, 0, this.center.x, this.center.y)
            let uAngle = uniforms.createUniform("u_angle", GfxUniformType.Vec4)
            this._setScalarUniform(renderer, uAngle, 1, this.angle)
            let uScale = uniforms.createUniform("u_scale", GfxUniformType.Vec4)
            this._setScalarUniform(renderer, uScale, 2, this.scale)
            let uTSize = uniforms.createUniform("u_tSize", GfxUniformType.Vec4)
            this._setVec2Uniform(renderer, uTSize, 3, Float64(renderer.width), Float64(renderer.height))

            // 全屏 quad submit（覆盖写 state）
            this.submitQuad(viewId, prog)

            // 诊断日志（常驻）：点阵 pass 的输入/输出 RT 句柄与参数；该 pass 的着色器
            // 输出 average*10-5+pattern ∈ [-9,9]，在 RGBA16F 中保留负值，需下游正确钳制。节流避免刷屏。
            this._debugPassCount += 1
            if (this._debugPassCount <= 3 || this._debugPassCount % 300 == 0) {
                @LogDebug(["dotscreen", "pass #${this._debugPassCount}: view=" + viewId.toString() +
                              " renderToScreen=" + this.renderToScreen.toString() +
                              " writeBuffer.idx=" + writeBuffer.idx.toString() +
                              " readBuffer.idx=" + readBuffer.idx.toString() +
                              " center=(" + this.center.x.toString() + "," +
                              this.center.y.toString() + ")" +
                              " angle=" + this.angle.toString() +
                              " scale=" + this.scale.toString() +
                              " tSize=" + renderer.width.toString() + "x" +
                              renderer.height.toString()])
            }
        } else {
            @LogTrace(["dotscreen", "dot_screen shader compile failed, skip pass"])
        }
    }

    /**
     * @brief[zh-cn] 释放 dot screen pass 占用的所有 GPU 资源
     * @explain[zh-cn] dot_screen shader program 由 PostProcessingShaders 全局管理，不在此 dispose；
     *         全屏 quad 由 EffectComposer 持单例统一管理。
     *
     * @brief[en] Releases all GPU resources held by the dot screen pass
     * @explain[en] The dot_screen shader program is managed globally by PostProcessingShaders and is not disposed
     *         here; the full-screen quad is managed as a singleton by EffectComposer.
     */
    public override func release(): Bool {
        this._dotScreenProg = None
        if (let Some(u) <- this._uniforms) {
            u.release()
        }
        this._uniforms = None
        @LogTrace(["dotscreen", "released"])
        return true
    }
}
