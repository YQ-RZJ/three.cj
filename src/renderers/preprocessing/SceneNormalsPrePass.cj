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
 * @file[zh-cn] SceneNormalsPrePass 场景法线预 pass
 * @brief[zh-cn] 主 pass 前把不透明场景几何的 view 空间法线写入颜色 RT
 * @explain[zh-cn] 与 SceneDepthPrePass 同理，每个主视（单眼 / VR·XR 左右眼）独立一份 RT；
 *          编码为 0.5+0.5（与后处理 normal pass 一致），并通过后端预处理绑定接口
 *          以 `s_sceneNormals` 登记，供后处理 pass 查询复用，避免重复渲染场景几何。
 *
 * @file[en] SceneNormalsPrePass scene normals pre-pass
 * @brief[en] Writes view-space normals of opaque scene geometry into a color RT before the main pass
 * @explain[en] Same as SceneDepthPrePass: one RT per main view (single eye / VR·XR eyes), encoded as
 *          0.5+0.5 (matching the post-processing normal pass), registered through the backend's
 *          pre-pass binding API as `s_sceneNormals` so post passes can reuse it and avoid re-rendering geometry.
 *
 * @package three.renderers.preprocessing
 */
package three.renderers.preprocessing

import three.renderers.ThreeRenderer
import three.renderers.common.*
import three.renderers._interfaces.IShaderProgram
import three.renderers._gfx.*
import three.renderers.cameras.Camera
import three.scene.scenegraph.Scene
import three.utils.memory.PtrArray
import three.utils.log.*
import three.utils.log.macros.*
import std.collection.*

/**
 * 单个主视的法线目标（颜色 RT + 深度附件 + 预 pass view id）。
 */
private class NormalTarget {
    var colorTex: GfxTextureHandle = GfxTextureHandle.INVALID
    var frameBuffer: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID
    var passViewId: UInt16 = 0u16
    var width: Int64 = 0
    var height: Int64 = 0

    init() {}
}

/**
 * @brief[zh-cn] 场景法线预 pass
 *
 * @brief[en] Scene normals pre-pass
 */
public class SceneNormalsPrePass <: PreProcessingPass {
    /** 后处理复用该法线纹理时使用的 sampler 名。 */
    public static let SAMPLER_NAME: String = "s_sceneNormals"
    /** 登记纹理 stage（仅自定义着色器 draw 绑定，不影响后处理直接按名查询）。 */
    public static let TEXTURE_STAGE: UInt8 = 12u8

    private let _geom: PrePassGeometryCache = PrePassGeometryCache()
    private var _targets: HashMap<UInt16, NormalTarget> = HashMap<UInt16, NormalTarget>()
    private var _pipeline: Option<PreProcessingPipeline> = None
    private var _fallbackViewId: UInt16 = 254u16
    private var _program: Option<IShaderProgram> = None
    private var _viewMem: Option<PtrArray<Float32>> = None
    private var _projMem: Option<PtrArray<Float32>> = None
    private var _mtxMem: Option<PtrArray<Float32>> = None

    /**
     * @brief[zh-cn] 构造场景法线预 pass
     *
     * @brief[en] Constructs the scene normals pre-pass
     */
    public init() {
        super(passName: "SceneNormals")
    }

    public override func onAttach(pipeline: PreProcessingPipeline): Unit {
        this._pipeline = Some(pipeline)
    }

    /**
     * @brief[zh-cn] 在指定主视主 pass 前渲染场景法线并登记产物
     *
     * @brief[en] Renders scene normals for the given view and registers the output
     */
    public override func prepare(renderer: ThreeRenderer, scene: Scene, camera: Camera, viewId: UInt16,
        width: Int64, height: Int64): Unit {
        if (width <= 0 || height <= 0) {
            return
        }
        let target = this._getOrCreateTarget(renderer, viewId, width, height)
        if (!target.frameBuffer.isValid || !target.colorTex.isValid) {
            return
        }
        this._renderNormals(renderer, scene, camera, target)
        // 登记产物（stage 仅用于自定义着色器 draw；后处理按名查询）
        let samplerFlags = UInt32(GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP)
        renderer.gfxBackend().setViewPrePassTexture(viewId, SceneNormalsPrePass.SAMPLER_NAME,
            SceneNormalsPrePass.TEXTURE_STAGE, target.colorTex, samplerFlags)
    }

    public override func release(): Bool {
        if (let Some(pipeline) <- this._pipeline) {
            for ((_, t) in this._targets) {
                if (t.frameBuffer.isValid) {
                    pipeline.renderer.gfxBackend().destroyFrameBuffer(t.frameBuffer)
                }
            }
            this._targets.clear()
            this._geom.release(pipeline.renderer)
        }
        this._program = None
        return true
    }

    private func _getOrCreateTarget(renderer: ThreeRenderer, viewId: UInt16, width: Int64,
        height: Int64): NormalTarget {
        let target = if (let Some(t) <- this._targets.get(viewId)) {
            t
        } else {
            let t = NormalTarget()
            t.passViewId = if (let Some(p) <- this._pipeline) {
                p.allocViewId()
            } else {
                let id = this._fallbackViewId
                this._fallbackViewId = UInt16(UInt16(this._fallbackViewId) + 1u16)
                id
            }
            this._targets.add(viewId, t)
            t
        }
        if (!target.frameBuffer.isValid || target.width != width || target.height != height) {
            if (target.frameBuffer.isValid) {
                renderer.gfxBackend().destroyFrameBuffer(target.frameBuffer)
                target.frameBuffer = GfxFrameBufferHandle.INVALID
                target.colorTex = GfxTextureHandle.INVALID
            }
            let flags: UInt64 = GfxTextureFlag.RT | GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP
            let colorTex = renderer.gfxBackend().createTexture2D(UInt16(width), UInt16(height), false, 1u16,
                GfxTextureFormat.RGBA16F, flags, None)
            let depthTex = renderer.gfxBackend().createTexture2D(UInt16(width), UInt16(height), false, 1u16,
                GfxTextureFormat.D24S8, flags, None)
            if (!colorTex.isValid || !depthTex.isValid) {
                if (colorTex.isValid) { renderer.gfxBackend().destroyTexture(colorTex) }
                if (depthTex.isValid) { renderer.gfxBackend().destroyTexture(depthTex) }
                return target
            }
            let handles = Array<GfxTextureHandle>(2, { i => if (i == 0) { colorTex } else { depthTex } })
            let fb = renderer.gfxBackend().createFrameBufferFromHandles(handles, true)
            if (!fb.isValid) {
                renderer.gfxBackend().destroyTexture(colorTex)
                renderer.gfxBackend().destroyTexture(depthTex)
                return target
            }
            target.colorTex = colorTex
            target.frameBuffer = fb
            target.width = width
            target.height = height
        }
        return target
    }

    private func _renderNormals(renderer: ThreeRenderer, scene: Scene, camera: Camera, target: NormalTarget): Unit {
        let backend = renderer.gfxBackend()
        let w = UInt16(target.width)
        let h = UInt16(target.height)
        let passViewId = target.passViewId

        backend.setViewRect(passViewId, 0u16, 0u16, w, h)
        backend.setViewFrameBuffer(passViewId, target.frameBuffer)
        // 清屏 0.5,0.5,1.0（view 空间 +Z 法线），ABGR 编码，与 ScenePass 法线 RT 一致
        backend.setViewClear(passViewId, GfxClearFlag.COLOR | GfxClearFlag.DEPTH, 0x00FF8080u32,
            depth: 1.0f32, stencil: 0u8)

        let viewMem = this._ensureMem(0)
        let projMem = this._ensureMem(1)
        _writeMatrix(viewMem, camera.matrixWorldInverse.elements)
        _writeMatrix(projMem, camera.projectionMatrix.elements)
        backend.setViewTransform(passViewId, viewMem, projMem)

        if (let Some(prog) <- this._resolveProgram()) {
            let layout = this._geom.ensureLayout(renderer)
            let mtxMem = this._ensureMem(2)
            for (ro in renderer.getSceneMeshes(scene, visibleOnly: true)) {
                if (ro.material.transparent) {
                    continue
                }
                let vb = this._geom.vertexBuffer(renderer, ro.geometry)
                if (!vb.isValid) {
                    continue
                }
                _writeMatrix(mtxMem, ro.worldMatrix.elements)
                backend.setTransform(mtxMem, num: 1u16)
                backend.setVertexBufferWithLayout(0u8, vb, layout, startVertex: 0u32, numVertices: 0xFFFFFFFFu32)
                let ib = this._geom.indexBuffer(renderer, ro.geometry)
                if (ib.isValid) {
                    backend.setIndexBuffer(ib, firstIndex: 0u32, numIndices: 0xFFFFFFFFu32)
                }
                backend.setState(GfxState.WRITE_RGB | GfxState.WRITE_A | GfxState.WRITE_Z |
                    GfxState.DEPTH_TEST_LESS | GfxState.FRONT_CCW, rgba: 0x00000000u32)
                backend.submit(passViewId, prog, depth: 0u32, blend: 0xFFu8)
            }
            backend.touchView(passViewId)
        }
    }

    private func _resolveProgram(): Option<GfxProgramHandle> {
        if (this._program.isNone()) {
            if (let Some(p) <- PreProcessingShaders.get("scenenormals")) {
                this._program = Some(p)
            } else {
                return None
            }
        }
        let sp = this._program.getOrThrow()
        if (!sp.gfxProgramHandle.isValid) {
            sp.compile()
        }
        if (!sp.gfxProgramHandle.isValid) {
            @LogWarn(["SceneNormalsPrePass", "scenenormals program compile failed"])
            return None
        }
        return Some(sp.gfxProgramHandle)
    }

    private func _ensureMem(slot: Int64): PtrArray<Float32> {
        if (slot == 0) {
            if (let Some(m) <- this._viewMem) { return m }
            let m = PtrArray<Float32>(16i64)
            this._viewMem = Some(m)
            return m
        }
        if (slot == 1) {
            if (let Some(m) <- this._projMem) { return m }
            let m = PtrArray<Float32>(16i64)
            this._projMem = Some(m)
            return m
        }
        if (let Some(m) <- this._mtxMem) { return m }
        let m = PtrArray<Float32>(16i64)
        this._mtxMem = Some(m)
        return m
    }
}
