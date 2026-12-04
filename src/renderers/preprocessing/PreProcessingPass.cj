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
 * @file[zh-cn] PreProcessingPass 预处理 pass 抽象基类
 * @brief[zh-cn] 在主渲染 pass 之前执行的预渲染 pass 基类（与后处理 Pass 对称）
 * @explain[zh-cn] 后处理 pass 处理的是"主 pass 之后"的画面；而软粒子、SSAO 输入、
 *          速度缓冲等需要在"主 pass 之前"准备数据。本基类提供统一的可注册预 pass 形态：
 *          - enabled：是否参与本帧执行
 *          - prepare(renderer, scene, camera, viewId, width, height)：在指定主视主 pass 前执行
 *          - setSize / release：资源生命周期
 *          框架（Renderer/ThreeRenderer）对单眼与 ArrayCamera（VR/XR 左右眼）都逐视调用
 *          prepare，因此预 pass 天然支持多摄像头。
 *
 * @file[en] PreProcessingPass pre-processing pass abstract base class
 * @brief[en] Base class for pre-render passes executed before the main render pass (symmetric to post-processing Pass)
 * @explain[en] Post-processing passes work on the image "after" the main pass; effects such as soft particles,
 *          SSAO inputs and velocity buffers need data prepared "before" the main pass. This base class
 *          provides a uniform registerable pre-pass shape:
 *          - enabled: whether the pass participates this frame
 *          - prepare(renderer, scene, camera, viewId, width, height): runs before the main pass of a view
 *          - setSize / release: resource lifecycle
 *          The framework (Renderer/ThreeRenderer) invokes prepare per view for both single-eye and
 *          ArrayCamera (VR/XR eyes), so pre-passes support multiple cameras naturally.
 *
 * @package three.renderers.preprocessing
 */
package three.renderers.preprocessing

import three.renderers.ThreeRenderer
import three.renderers.cameras.Camera
import three.scene.scenegraph.Scene
import three.utils.safe.IReleasable

/**
 * @brief[zh-cn] 预处理 pass 抽象基类
 *
 * @brief[en] Pre-processing pass abstract base class
 */
public open class PreProcessingPass <: IReleasable {
    /**
     * @brief[zh-cn] 是否参与本帧执行，默认 true
     *
     * @brief[en] Whether the pass participates this frame; default true
     */
    public var enabled: Bool = true

    /**
     * @brief[zh-cn] pass 名称（调试/日志用）
     *
     * @brief[en] Pass name (for debug/logging)
     */
    public let passName: String

    /**
     * @brief[zh-cn] 本 pass 独占的渲染 view id（挂载到 pipeline 时分配，可选）
     *
     * @brief[en] Render view id owned by this pass (allocated on attach to a pipeline; optional)
     */
    private var _viewId: Option<UInt16> = None

    /**
     * @brief[zh-cn] 构造预处理 pass
     * @param[zh-cn] passName 名称（调试/日志用）
     *
     * @brief[en] Constructs a pre-processing pass
     * @param[en] passName Name (for debug/logging)
     */
    public init(passName!: String = "") {
        this.passName = passName
    }

    /**
     * @brief[zh-cn] 本 pass 独占的 view id（未分配为 None）
     * @return[zh-cn] view id
     *
     * @brief[en] The view id owned by this pass (None when unassigned)
     * @return[en] View id
     */
    public func viewId(): Option<UInt16> {
        return this._viewId
    }

    /**
     * @brief[zh-cn] 记录本 pass 独占的 view id
     * @param[zh-cn] id view id
     *
     * @brief[en] Records the view id owned by this pass
     * @param[en] id View id
     */
    public func assignViewId(id: UInt16): Unit {
        this._viewId = Some(id)
    }

    /**
     * @brief[zh-cn] 挂载到 pipeline 时的钩子
     * @param[zh-cn] pipeline 所属 pipeline
     * @explain[zh-cn] 需要独立 view id 的 pass 在此调用 pipeline.allocViewId() 申请。基类默认 no-op。
     *
     * @brief[en] Hook called when attached to a pipeline
     * @param[en] pipeline The owning pipeline
     * @explain[en] Passes needing their own view id request one via pipeline.allocViewId() here. Base defaults to no-op.
     */
    public open func onAttach(pipeline: PreProcessingPipeline): Unit {
    }

    /**
     * @brief[zh-cn] 在指定主视的主 pass 之前执行
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] scene 场景
     * @param[zh-cn] camera 该主视相机（ArrayCamera 时为单眼相机）
     * @param[zh-cn] viewId 该主视 viewId（预 pass 产物的绑定键）
     * @param[zh-cn] width 该主视视口宽（像素）
     * @param[zh-cn] height 该主视视口高（像素）
     * @explain[zh-cn] 基类默认 no-op，子类必须覆写。执行时已在渲染命令线程上。
     *
     * @brief[en] Runs before the main pass of the given view
     * @param[en] renderer Renderer
     * @param[en] scene Scene
     * @param[en] camera Camera of this view (per-eye camera for ArrayCamera)
     * @param[en] viewId View id of this main view (binding key for the pass output)
     * @param[en] width Viewport width of this view (pixels)
     * @param[en] height Viewport height of this view (pixels)
     * @explain[en] Base defaults to no-op; subclasses must override. Runs on the render command thread.
     */
    public open func prepare(renderer: ThreeRenderer, scene: Scene, camera: Camera, viewId: UInt16,
        width: Int64, height: Int64): Unit {
    }

    /**
     * @brief[zh-cn] 通知 pass 视口尺寸变化
     * @param[zh-cn] width 宽（像素）
     * @param[zh-cn] height 高（像素）
     *
     * @brief[en] Notifies the pass of a viewport size change
     * @param[en] width Width (pixels)
     * @param[en] height Height (pixels)
     */
    public open func setSize(width: Int64, height: Int64): Unit {
    }

    /**
     * @brief[zh-cn] 释放 pass 持有的 GPU 资源
     * @return[zh-cn] 固定返回 true
     *
     * @brief[en] Releases GPU resources held by the pass
     * @return[en] Always true
     */
    public open func release(): Bool {
        return true
    }
}
