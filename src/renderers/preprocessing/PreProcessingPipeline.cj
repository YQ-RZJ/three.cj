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
 * @file[zh-cn] PreProcessingPipeline 预处理 pass 链调度器
 * @brief[zh-cn] 在主渲染 pass 之前调度注册的预 pass（与 EffectComposer 对称）
 * @explain[zh-cn] 用法：
 *         let pre = PreProcessingPipeline(renderer)
 *         pre.addPass(SceneDepthPrePass())
 *         // 每帧：renderer.render(scene, camera) 之前无需手动调用，
 *         //       pipeline 构造时已把调度闭包注入 ThreeRenderer 的预处理钩子；
 *         //       框架会在每个主视主 pass 前逐 pass 执行 prepare。
 *         与后处理不同，预处理不需要额外 RT ping-pong：各 pass 自行管理产物，
 *         并通过 renderer.backend 的预处理绑定接口把产物暴露给主 pass draw。
 *         view id 由本 pipeline 统一分配（从 248 起，避开主视 0/1、阴影 64+、
 *         后处理 230+ 等既有段），避免各 pass 硬编码冲突。
 *
 * @file[en] PreProcessingPipeline pre-processing pass chain scheduler
 * @brief[en] Schedules registered pre-passes before the main render pass (symmetric to EffectComposer)
 * @explain[en] Usage:
 *         let pre = PreProcessingPipeline(renderer)
 *         pre.addPass(SceneDepthPrePass())
 *         // No manual call needed before renderer.render(scene, camera) each frame:
 *         // the pipeline injects its dispatch closure into ThreeRenderer's pre-processing hook
 *         // on construction, and the framework runs prepare for each pass per main view.
 *         Unlike post-processing, pre-processing needs no RT ping-pong: each pass manages its own
 *         outputs and exposes them to main-pass draws through the backend's pre-pass binding API.
 *         View ids are allocated uniformly by this pipeline (starting at 248, avoiding main 0/1,
 *         shadow 64+, post-processing 230+, etc.) so passes do not hardcode conflicting ids.
 *
 * @package three.renderers.preprocessing
 */
package three.renderers.preprocessing

import three.renderers.ThreeRenderer
import three.renderers.cameras.Camera
import three.scene.scenegraph.Scene
import three.utils.safe.IReleasable
import std.collection.*

/**
 * @brief[zh-cn] 预处理 pass 链调度器
 *
 * @brief[en] Pre-processing pass chain scheduler
 */
public class PreProcessingPipeline <: IReleasable {
    /**
     * @brief[zh-cn] 渲染器引用
     *
     * @brief[en] Renderer reference
     */
    public let renderer: ThreeRenderer

    /**
     * @brief[zh-cn] pass 链（有序）
     *
     * @brief[en] The pass chain (ordered)
     */
    public var passes: ArrayList<PreProcessingPass> = ArrayList<PreProcessingPass>()

    /**
     * @brief[zh-cn] 下一个可分配的预 pass view id（从 248 起）
     * @explain[zh-cn] 248..255 避开主视 0/1、阴影段 64+、后处理段 230+ 与
     *                 反射 237/238，尽量降低冲突概率；XR 双眼最多再占 2 个。
     *
     * @brief[en] Next allocatable pre-pass view id (starting at 248)
     * @explain[en] 248..255 avoids main 0/1, shadow 64+, post-processing 230+, and
     *                 reflection 237/238, minimizing conflicts; XR stereo adds at most 2.
     */
    private var _nextViewId: UInt16 = 248u16

    /**
     * @brief[zh-cn] 构造预处理 pipeline，并把调度闭包注入渲染器
     * @param[zh-cn] renderer 渲染器
     * @explain[zh-cn] 注入的闭包在每主视主 pass 前被调用（渲染线程内），
     *                因此在 pass.prepare 中可直接调用后端 API。
     *
     * @brief[en] Constructs the pre-processing pipeline and injects its dispatch closure into the renderer
     * @param[en] renderer Renderer
     * @explain[en] The injected closure is called before each main view's main pass (inside the render thread),
     *                so pass.prepare can call backend APIs directly.
     */
    public init(renderer: ThreeRenderer) {
        this.renderer = renderer
        renderer.setPreProcessingHook(Some({ scene, camera, viewId, width, height =>
            this._prepareView(scene, camera, viewId, width, height)
        }))
    }

    /**
     * @brief[zh-cn] 注册一个预 pass
     * @param[zh-cn] pass 预 pass
     *
     * @brief[en] Registers a pre-pass
     * @param[en] pass Pre-pass
     */
    public func addPass(pass: PreProcessingPass): Unit {
        pass.onAttach(this)
        this.passes.add(pass)
    }

    /**
     * @brief[zh-cn] 分配一个预 pass 专用 view id
     * @return[zh-cn] view id
     *
     * @brief[en] Allocates a view id dedicated to a pre-pass
     * @return[en] View id
     */
    public func allocViewId(): UInt16 {
        let id = this._nextViewId
        this._nextViewId = UInt16(UInt16(this._nextViewId) + 1u16)
        return id
    }

    /**
     * @brief[zh-cn] 执行某主视的预处理链（框架每主视调用一次）
     * @param[zh-cn] scene 场景
     * @param[zh-cn] camera 该主视相机
     * @param[zh-cn] viewId 该主视 viewId
     * @param[zh-cn] width 该主视视口宽（像素）
     * @param[zh-cn] height 该主视视口高（像素）
     *
     * @brief[en] Runs the pre-processing chain for one main view (called once per view by the framework)
     */
    private func _prepareView(scene: Scene, camera: Camera, viewId: UInt16, width: Int64, height: Int64): Unit {
        // 先清空该主视上一帧的绑定：禁用/移除的 pass 不会再留下过期产物。
        this.renderer.gfxBackend().clearViewPrePassBindings(viewId)
        for (pass in this.passes) {
            if (!pass.enabled) {
                continue
            }
            pass.prepare(this.renderer, scene, camera, viewId, width, height)
        }
    }

    /**
     * @brief[zh-cn] 通知所有 pass 视口尺寸变化
     * @param[zh-cn] width 宽（像素）
     * @param[zh-cn] height 高（像素）
     * @explain[zh-cn] pass.setSize 可能创建/销毁 GPU 资源，必须在渲染线程执行。
     *
     * @brief[en] Notifies all passes of a viewport size change
     * @param[en] width Width (pixels)
     * @param[en] height Height (pixels)
     * @explain[en] pass.setSize may create/destroy GPU resources, so it must run on the render thread.
     */
    public func setSize(width: Int64, height: Int64): Unit {
        this.renderer.runOnRenderThread({ =>
            for (pass in this.passes) {
                pass.setSize(width, height)
            }
        })
    }

    /**
     * @brief[zh-cn] 释放 pipeline：清除渲染器钩子并释放所有 pass
     * @return[zh-cn] 固定返回 true
     *
     * @brief[en] Releases the pipeline: clears the renderer hook and releases every pass
     * @return[en] Always true
     */
    public func release(): Bool {
        this.renderer.setPreProcessingHook(None)
        this.renderer.runOnRenderThread({ =>
            for (pass in this.passes) {
                pass.release()
            }
        })
        this.passes.clear()
        return true
    }
}
