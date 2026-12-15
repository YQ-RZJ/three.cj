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
 * @file[zh-cn] BgfxRenderPass 场景渲染 pass
 * @brief[zh-cn] 场景渲染 pass —— 把场景/相机渲染到 composer 的 readBuffer
 * @explain[zh-cn] 持有 scene + camera。render() 流程：
 *         1. bgfx_set_view_frame_buffer(viewId=0, readBuffer)：把主 view 输出指向 readBuffer
 *         2. bgfx_set_view_clear(0, COLOR|DEPTH, clearColor, 1.0, 0)
 *         3. renderer.render(scene, camera)：经 ThreeRenderer.render 委托 backend
 *         needsSwap=true（pass 后 composer 交换 buffer，下一 pass 从此读）。
 *         注意：本引擎 ThreeRenderer.render 内部委托到渲染线程，因此本 pass 的 render 仅设置
 *         view 0 的 frame buffer + clear，真正的场景绘制由 renderer.render(scene, camera) 完成。
 *
 * @file[en] BgfxRenderPass scene renderers pass
 * @brief[en] Scene renderers pass - renders the scene/camera into the composer's readBuffer
 * @explain[en] Holds scene + camera. render() flow:
 *         1. bgfx_set_view_frame_buffer(viewId=0, readBuffer): points the main view output to readBuffer
 *         2. bgfx_set_view_clear(0, COLOR|DEPTH, clearColor, 1.0, 0)
 *         3. renderer.render(scene, camera): delegated to the backend via ThreeRenderer.render
 *         needsSwap=true (composer swaps the buffer after this pass; the next pass reads from it).
 *         Note: ThreeRenderer.render internally delegates to the render thread, so this pass's render
 *         only sets view 0's frame buffer + clear; the actual scene drawing is done by renderer.render.
 *
 * @package three.renderers.postprocessing
 */
package three.renderers.postprocessing

import three.renderers._gfx.*
import three.renderers.buffer.*
import three.renderers.geometry.*
import three.scene.objects.*
import three.core.time.*
import three.renderers.rendertarget.*
import three.core.event.*
import three.renderers.materials.*
import three.scene.scenegraph.*
import three.renderers.cameras.*
import three.renderers.ThreeRenderer
import three.utils.log.*
import three.utils.log.macros.*
import three.profiler.*
import three.profiler.macros.*

/**
 * @brief[zh-cn] 场景渲染 pass
 * @explain[zh-cn] 把 scene/camera 渲染到 composer 的 readBuffer。
 *
 * @brief[en] Scene renderers pass
 * @explain[en] Renders the scene/camera into the composer's readBuffer.
 */
public class RenderPass <: Pass {
    /**
     * @brief[zh-cn] 待渲染场景
     *
     * @brief[en] Scene to render
     */
    public let scene: Scene

    /**
     * @brief[zh-cn] 待渲染相机
     *
     * @brief[en] Camera to render with
     */
    public let camera: Camera

    /**
     * @brief[zh-cn] override material（可选）
     *
     * @brief[en] Override material (optional)
     */
    public var overrideMaterial: Option<Material> = Option<Material>.None

    /**
     * @brief[zh-cn] clear color（可选）
     *
     * @brief[en] Clear color (optional)
     */
    public var clearColor: Option<UInt32> = None

    /**
     * @brief[zh-cn] clear alpha（可选）
     *
     * @brief[en] Clear alpha (optional)
     */
    public var clearAlpha: Option<Float64> = None

    /**
     * @brief[zh-cn] 是否清深度
     *
     * @brief[en] Whether to clear the depth buffer
     */
    public var clearDepth: Bool = false

    /**
     * @brief[zh-cn] 离屏渲染视口（由 setSize 决定；None 时沿用 renderer 尺寸，保持既有满分辨率行为）
     * @explain[zh-cn] EffectComposer 以半分辨率 setSize 本 pass 时，视口自动收敛到该半分辨率，
     * 与 composer 的 half-res readBuffer 匹配，从而把场景真正降采样渲染（供降采样 + 上采样链路使用）。
     * 满分辨率时视口等于 renderer 尺寸，与改造前逐值一致（无回归）。
     *
     * @brief[en] Offscreen render viewport (derived from setSize; when None, the renderer size is used, preserving the previous full-resolution behaviour)
     * @explain[en] When EffectComposer setSizes this pass to half resolution, the viewport contracts to that half resolution so it
     * matches the composer's half-res readBuffer, genuinely downsampling the scene render (for downsample + upsample chains).
     * At full resolution the viewport equals the renderer size and is value-identical to before (no regression).
     */
    private var _viewport: Option<(Int32, Int32, Int32, Int32)> = None

    /**
     * @brief[zh-cn] 构造 RenderPass
     * @param[zh-cn] scene 场景
     * @param[zh-cn] camera 相机
     *
     * @brief[en] Constructs RenderPass
     * @param[en] scene Scene
     * @param[en] camera Camera
     */
    public init(scene: Scene, camera: Camera) {
        super()
        this.scene = scene
        this.camera = camera
        // RenderPass 默认 clear=true（每帧清 readBuffer）
        this.clear = true
        // 关键：RenderPass 不交换 buffer。
        // 场景画进 readBuffer 后保持 readBuffer=场景结果，下一 pass 从 readBuffer 采样场景。
        // 若设 needsSwap=true，swap 后 readBuffer 变成空 buffer → 后续 pass 从空 buffer 采样 → 全黑。
        this.needsSwap = false
        // 终结器兜底：GC 回收时自动执行 dispose()（函数值捕获 this，非 open 类构造器允许）
        this._finalizerFallback = Some({ => let _ = this.release() })
    }

    /**
     * @brief[zh-cn] 渲染场景到 readBuffer
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] writeBuffer 写 buffer（本 pass 不用）
     * @param[zh-cn] readBuffer 读 buffer（本 pass 的渲染目标）
     * @param[zh-cn] deltaTime 帧间隔
     *
     * @brief[en] Renders the scene into the readBuffer
     * @param[en] renderer Renderer
     * @param[en] writeBuffer Write buffer (unused by this pass)
     * @param[en] readBuffer Read buffer (render target of this pass)
     * @param[en] deltaTime Frame delta time
     */
    @Zone[three.renderers.postprocessing.RenderPass.render, name=renderPass]
    public override func render(
        renderer: ThreeRenderer,
        writeBuffer: GfxFrameBufferHandle,
        readBuffer: GfxFrameBufferHandle,
        deltaTime: Float64
    ): Unit {
        // 1. 把主 view 0 的输出 frame buffer 指向 readBuffer（经渲染线程序列化）
        let clearColVal: UInt32 = if (let Some(c) <- this.clearColor) { c } else { renderer.clearColor }
        renderer.backend.setViewFrameBuffer(renderer.viewId, readBuffer)

        // 2. 离屏渲染场景到 readBuffer（不触发 bgfx_frame，由 EffectComposer 链尾统一 present）
        renderer.renderToView(this.scene, this.camera, viewId: Some(renderer.viewId),
            viewport: this._viewport, clearColor: Some(clearColVal))
    }

    /**
     * @brief[zh-cn] 尺寸变化：记录与 readBuffer 匹配的离屏视口
     * @param[zh-cn] width 目标宽（像素）
     * @param[zh-cn] height 目标高（像素）
     *
     * @brief[en] Size change: records the offscreen viewport matching the readBuffer
     * @param[en] width Target width (pixels)
     * @param[en] height Target height (pixels)
     */
    public override func setSize(width: Int64, height: Int64): Unit {
        this._viewport = Some((0i32, 0i32, Int32(width), Int32(height)))
    }
}
