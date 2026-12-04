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
 * @file[zh-cn] SceneColorCapture 不透明场景颜色捕获
 * @brief[zh-cn] 主 pass 前把本帧不透明场景颜色渲染到独立 RT，供背景扭曲采样
 * @explain[zh-cn] 背景扭曲（Effekseer material 6）需要「已渲染背景」的颜色。
 *          本类通过渲染器级捕获钩子，复用本帧已收集的 renderItems，只画不透明项到
 *          一张 RGBA16F RT（D24S8 深度附件），并通过后端预处理绑定接口发布为
 *          `s_sceneColor`（stage 10）与 `u_sceneColorParams`（x=flipY, w=1 有效）。
 *          每主视（单眼 / VR·XR 左右眼）独立一份 RT，与场景深度/法线预 pass 一致。
 *
 * @file[en] SceneColorCapture opaque scene color capture
 * @brief[en] Renders this frame's opaque scene color into a dedicated RT before the main pass
 * @explain[en] Back-distortion (Effekseer material 6) needs the already-rendered background color.
 *          This class uses the renderer-level capture hook to reuse this frame's collected renderItems,
 *          drawing only opaque items into an RGBA16F RT (D24S8 depth attachment), and publishes it through
 *          the backend's pre-pass binding API as `s_sceneColor` (stage 10) plus
 *          `u_sceneColorParams` (x=flipY, w=1 valid). One RT per main view (single eye / VR·XR eyes),
 *          consistent with the scene depth/normal pre-passes.
 *
 * @package three.renderers.preprocessing
 */
package three.renderers.preprocessing

import three.renderers.ThreeRenderer
import three.renderers.common.*
import three.renderers._gfx.*
import three.renderers.cameras.Camera
import three.scene.scenegraph.Scene
import three.utils.safe.IReleasable
import three.utils.log.*
import three.utils.log.macros.*
import std.collection.*

/**
 * 单个主视的场景颜色捕获目标。
 */
private class ColorTarget {
    var colorTex: GfxTextureHandle = GfxTextureHandle.INVALID
    var frameBuffer: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID
    var passViewId: UInt16 = 0u16
    var width: Int64 = 0
    var height: Int64 = 0

    init() {}
}

/**
 * @brief[zh-cn] 不透明场景颜色捕获
 * @explain[zh-cn] 构造时把捕获闭包注入 ThreeRenderer；框架在每主视主 pass 前调用，
 *          复用当前 renderItems 绘制不透明项，无需重新遍历场景、也不嵌套 _renderPass。
 *
 * @brief[en] Opaque scene color capture
 * @explain[en] Injects a capture closure into ThreeRenderer on construction; the framework calls it before
 *          each main view's main pass, reusing current renderItems to draw opaque items without re-walking
 *          the scene or nesting _renderPass.
 */
public class SceneColorCapture <: IReleasable {
    /** 背景扭曲采样场景颜色使用的 sampler 名。 */
    public static let SAMPLER_NAME: String = "s_sceneColor"
    /** 场景颜色参数 uniform 名（x=flipY, y/z=0, w=1 表示有效）。 */
    public static let PARAMS_UNIFORM: String = "u_sceneColorParams"
    /** 场景颜色纹理 stage（仅自定义着色器 draw 绑定）。 */
    public static let TEXTURE_STAGE: UInt8 = 10u8

    private let _renderer: ThreeRenderer
    private var _targets: HashMap<UInt16, ColorTarget> = HashMap<UInt16, ColorTarget>()
    // 捕获 view id：244 起（避开主视 0/1、阴影 64+、后处理 230+、深度/法线预 pass 248+）
    private var _nextViewId: UInt16 = 244u16
    // 释放标记：保证 release 幂等（与 IReleasable.release 约定一致）
    private var _released: Bool = false

    /**
     * @brief[zh-cn] 构造并注册场景颜色捕获
     * @param[zh-cn] renderer 渲染器
     *
     * @brief[en] Constructs and registers the scene color capture
     * @param[en] renderer Renderer
     */
    public init(renderer: ThreeRenderer) {
        this._renderer = renderer
        renderer.setSceneColorCaptureHook(Some({ scene, camera, renderItems, renderContext, viewId, viewport =>
            this._capture(scene, camera, renderItems, renderContext, viewId, viewport)
        }))
    }

    /**
     * @brief[zh-cn] 当前是否仍可释放
     * @return[zh-cn] true 表示尚未释放
     *
     * @brief[en] Whether the capture is still releasable
     * @return[en] True when not yet released
     */
    public prop releasable: Bool {
        get() {
            !this._released
        }
    }

    /**
     * @brief[zh-cn] 释放捕获 RT 并移除渲染器钩子（幂等）
     * @return[zh-cn] 本次是否执行了释放（重复调用返回 false）
     *
     * @brief[en] Releases capture RTs and removes the renderer hook (idempotent)
     * @return[en] Whether this call performed the release (false when already released)
     */
    public func release(): Bool {
        if (this._released) {
            return false
        }
        this._released = true
        this._renderer.setSceneColorCaptureHook(None)
        for ((_, t) in this._targets) {
            if (t.frameBuffer.isValid) {
                this._renderer.gfxBackend().destroyFrameBuffer(t.frameBuffer)
            }
        }
        this._targets.clear()
        return true
    }

    private func _capture(scene: Scene, camera: Camera, renderItems: ArrayList<RenderItem>,
        renderContext: RenderContext, viewId: UInt16, viewport: (Int32, Int32, Int32, Int32)): Unit {
        if (this._released) {
            return
        }
        let width = Int64(viewport[2])
        let height = Int64(viewport[3])
        if (width <= 0 || height <= 0) {
            return
        }
        let backend = this._renderer.gfxBackend()
        let target = this._getOrCreateTarget(viewId, width, height)
        if (!target.frameBuffer.isValid || !target.colorTex.isValid) {
            return
        }
        // 捕获 view 绑定到自己的 FB，再用本帧 renderItems 画不透明项
        backend.setViewFrameBuffer(target.passViewId, target.frameBuffer)
        this._renderer.drawOpaqueCapture(scene, camera, renderItems, renderContext, target.passViewId, viewport)
        // 0 个不透明项时也要 touch，保证 RT 被清屏
        backend.touchView(target.passViewId)

        let samplerFlags = UInt32(GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP)
        backend.setViewPrePassTexture(viewId, SceneColorCapture.SAMPLER_NAME,
            SceneColorCapture.TEXTURE_STAGE, target.colorTex, samplerFlags)
        // bgfx 在 D3D/Vulkan/Metal 下 gl_FragCoord 为左上原点，采样屏幕 uv 需翻转 y
        let flipY = if (this._renderer.getRendererType().value() == GfxRendererType.OpenGL.value()) { 0.0 } else { 1.0 }
        backend.setViewPrePassVec4(viewId, SceneColorCapture.PARAMS_UNIFORM, flipY, 0.0, 0.0, 1.0)
    }

    private func _getOrCreateTarget(viewId: UInt16, width: Int64, height: Int64): ColorTarget {
        let backend = this._renderer.gfxBackend()
        let target = if (let Some(t) <- this._targets.get(viewId)) {
            t
        } else {
            let t = ColorTarget()
            t.passViewId = this._nextViewId
            this._nextViewId = UInt16(UInt16(this._nextViewId) + 1u16)
            this._targets.add(viewId, t)
            t
        }
        if (!target.frameBuffer.isValid || target.width != width || target.height != height) {
            if (target.frameBuffer.isValid) {
                backend.destroyFrameBuffer(target.frameBuffer)
                target.frameBuffer = GfxFrameBufferHandle.INVALID
                target.colorTex = GfxTextureHandle.INVALID
            }
            let flags: UInt64 = GfxTextureFlag.RT | GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP
            let colorTex = backend.createTexture2D(UInt16(width), UInt16(height), false, 1u16,
                GfxTextureFormat.RGBA16F, flags, None)
            let depthTex = backend.createTexture2D(UInt16(width), UInt16(height), false, 1u16,
                GfxTextureFormat.D24S8, flags, None)
            if (!colorTex.isValid || !depthTex.isValid) {
                if (colorTex.isValid) { backend.destroyTexture(colorTex) }
                if (depthTex.isValid) { backend.destroyTexture(depthTex) }
                return target
            }
            let handles = Array<GfxTextureHandle>(2, { i => if (i == 0) { colorTex } else { depthTex } })
            let fb = backend.createFrameBufferFromHandles(handles, true)
            if (!fb.isValid) {
                backend.destroyTexture(colorTex)
                backend.destroyTexture(depthTex)
                return target
            }
            target.colorTex = colorTex
            target.frameBuffer = fb
            target.width = width
            target.height = height
        }
        return target
    }
}
