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
 * @file[zh-cn] SceneDepthPrePass 场景线性深度预 pass
 * @brief[zh-cn] 主 pass 前把不透明场景几何的相机空间线性深度写入颜色 RT
 * @explain[zh-cn] 作为 PreProcessingPipeline 的一个内置 pass 实现（不再写死在渲染后端）：
 *          - 每个主视（单眼 / VR·XR 左右眼）独立一份 RGBA16F 深度 RT（D24S8 深度附件）
 *          - 用自己的预 pass view id 渲染不透明网格（透明物体不写背景深度）
 *          输出归一化线性深度 [0,1]（near→0, far→1，清屏 1.0），与后处理 `ssaodepth` 编码一致，
 *          后处理 pass 可直接复用；同时以 `s_sceneDepth`（stage 11）与
 *          `u_sceneDepthParams`（x=near, y=far, z=flipY）暴露给自定义着色器。
 *          软粒子着色器用 near/far 把归一化深度还原为世界距离再与自身线性深度比较。
 *
 * @file[en] SceneDepthPrePass scene linear-depth pre-pass
 * @brief[en] Writes camera-space linear depth of opaque scene geometry into a color RT before the main pass
 * @explain[en] Implemented as a built-in pass of PreProcessingPipeline (no longer hardcoded in the render backend):
 *          - One RGBA16F depth RT (D24S8 depth attachment) per main view (single eye / VR·XR eyes)
 *          - Renders opaque meshes with its own pre-pass view id (transparent objects do not write background depth)
 *          - Exposes the output through the backend's pre-pass binding API as `s_sceneDepth` (stage 11)
 *            and `u_sceneDepthParams` (x=near, y=far, z=flipY), effective only for custom shader materials
 *          Aligned with the soft-particle shader `efkSoftAlpha`: R = -(view-space z) (positive distance),
 *          0 means no scene geometry (clear color).
 *
 * @package three.renderers.preprocessing
 */
package three.renderers.preprocessing

import three.renderers.ThreeRenderer
import three.renderers.common.*
import three.renderers._interfaces.IShaderProgram
import three.renderers._interfaces.IUniformRegistry
import three.renderers._gfx.*
import three.renderers.buffer.*
import three.renderers.geometry.*
import three.renderers.materials.Material
import three.renderers.cameras.Camera
import three.scene.scenegraph.Scene
import three.utils.memory.PtrArray
import three.utils.log.*
import three.utils.log.macros.*
import std.collection.*

/**
 * 单个主视的场景深度目标（颜色 RT + 深度附件 + 预 pass view id）。
 */
private class DepthTarget {
    var colorTex: GfxTextureHandle = GfxTextureHandle.INVALID
    var frameBuffer: GfxFrameBufferHandle = GfxFrameBufferHandle.INVALID
    var passViewId: UInt16 = 0u16
    var width: Int64 = 0
    var height: Int64 = 0

    init() {}
}

/**
 * 预 pass 共享几何缓冲缓存（position + normal，按 BufferGeometry.id 缓存）。
 * 深度 pass 只用 position，法线 pass 用 position + normal；布局含两者，
 * 由着色器按需声明，未声明的属性不影响绑定。
 */
class PrePassGeometryCache {
    private var _vbCache: HashMap<Int64, GfxVertexBufferHandle> = HashMap<Int64, GfxVertexBufferHandle>()
    private var _ibCache: HashMap<Int64, GfxIndexBufferHandle> = HashMap<Int64, GfxIndexBufferHandle>()
    private var _layout: Option<GfxVertexLayoutHandle> = None

    func ensureLayout(renderer: ThreeRenderer): GfxVertexLayoutHandle {
        if (let Some(l) <- this._layout) {
            return l
        }
        let list = ArrayList<GfxAttributeDesc>()
        list.add(GfxAttributeDesc(GfxAttrib.Position, 3u8, GfxAttribType.Float, normalized: false, asInt: false))
        list.add(GfxAttributeDesc(GfxAttrib.Normal, 3u8, GfxAttribType.Float, normalized: false, asInt: false))
        let handle = renderer.gfxBackend().createVertexLayout(list.toArray())
        this._layout = Some(handle)
        return handle
    }

    func vertexBuffer(renderer: ThreeRenderer, geom: BufferGeometry): GfxVertexBufferHandle {
        if (let Some(vb) <- this._vbCache.get(geom.id)) {
            return vb
        }
        if (let Some(pos) <- geom.getAttribute("position")) {
            let count = pos.count
            if (count == 0) {
                return GfxVertexBufferHandle.INVALID
            }
            // position(3) + normal(3) = 每顶点 6 floats
            let data = PtrArray<UInt8>(count * 6 * 4)
            let normOpt = geom.getAttribute("normal")
            unsafe {
                let p = CPointer<Float32>(data.data())
                for (i in 0..count) {
                    p.write(i * 6, Float32(pos.getX(i)))
                    p.write(i * 6 + 1, Float32(pos.getY(i)))
                    p.write(i * 6 + 2, Float32(pos.getZ(i)))
                    if (let Some(n) <- normOpt) {
                        p.write(i * 6 + 3, Float32(n.getX(i)))
                        p.write(i * 6 + 4, Float32(n.getY(i)))
                        p.write(i * 6 + 5, Float32(n.getZ(i)))
                    } else {
                        p.write(i * 6 + 3, 0.0)
                        p.write(i * 6 + 4, 0.0)
                        p.write(i * 6 + 5, 1.0)
                    }
                }
            }
            let handle = renderer.gfxBackend().createVertexBuffer(this.ensureLayout(renderer), data, 0u16)
            this._vbCache.add(geom.id, handle)
            return handle
        }
        return GfxVertexBufferHandle.INVALID
    }

    func indexBuffer(renderer: ThreeRenderer, geom: BufferGeometry): GfxIndexBufferHandle {
        if (let Some(ib) <- this._ibCache.get(geom.id)) {
            return ib
        }
        if (let Some(idx) <- geom.index) {
            let count = idx.count
            if (count == 0) {
                return GfxIndexBufferHandle.INVALID
            }
            let data = PtrArray<UInt8>(count * 2)
            for (i in 0..count) {
                let v = UInt16(idx.getX(i))
                data.set(i * 2, UInt8(v & 0xFFu16))
                data.set(i * 2 + 1, UInt8((v >> 8) & 0xFFu16))
            }
            let handle = renderer.gfxBackend().createIndexBuffer(data, 0u16)
            this._ibCache.add(geom.id, handle)
            return handle
        }
        return GfxIndexBufferHandle.INVALID
    }

    func release(renderer: ThreeRenderer): Unit {
        for ((_, vb) in this._vbCache) {
            renderer.gfxBackend().destroyVertexBuffer(vb)
        }
        for ((_, ib) in this._ibCache) {
            renderer.gfxBackend().destroyIndexBuffer(ib)
        }
        if (let Some(l) <- this._layout) {
            renderer.gfxBackend().destroyVertexLayout(l)
            this._layout = None
        }
        this._vbCache.clear()
        this._ibCache.clear()
    }
}

/**
 * @brief[zh-cn] 场景线性深度预 pass
 * @explain[zh-cn] 注册到 PreProcessingPipeline 后，框架在每个主视主 pass 前自动执行；
 *          支持单眼与 VR/XR 多摄像头（每眼独立深度目标）。
 *
 * @brief[en] Scene linear-depth pre-pass
 * @explain[en] Once registered on a PreProcessingPipeline, the framework runs it before each main view's
 *          main pass; supports single-eye and VR/XR multi-camera (one depth target per eye).
 */
public class SceneDepthPrePass <: PreProcessingPass {
    /** 主 pass 采样场景深度使用的 sampler 名。 */
    public static let SAMPLER_NAME: String = "s_sceneDepth"
    /** 场景深度参数 uniform 名（x=near, y=far, z=flipY, w=0）。 */
    public static let PARAMS_UNIFORM: String = "u_sceneDepthParams"
    /** 场景深度纹理 stage（与内置 normalMap 共用，但只在自定义着色器 draw 绑定）。 */
    public static let TEXTURE_STAGE: UInt8 = 11u8

    private let _geom: PrePassGeometryCache = PrePassGeometryCache()
    private var _targets: HashMap<UInt16, DepthTarget> = HashMap<UInt16, DepthTarget>()
    private var _pipeline: Option<PreProcessingPipeline> = None
    // 未挂载 pipeline 时的兜底 view id 游标（正常路径不会用到）
    private var _fallbackViewId: UInt16 = 252u16
    private var _program: Option<IShaderProgram> = None
    // u_cameraNearFar 的 uniform 句柄与上传缓冲（复用）
    private var _uniforms: Option<IUniformRegistry> = None
    private var _nearFarUniform: Option<GfxUniformHandle> = None
    private var _nearFarMem: Option<PtrArray<Float32>> = None
    // 复用上传缓冲：view/proj/模型矩阵，避免逐帧逐对象堆分配
    private var _viewMem: Option<PtrArray<Float32>> = None
    private var _projMem: Option<PtrArray<Float32>> = None
    private var _mtxMem: Option<PtrArray<Float32>> = None

    /**
     * @brief[zh-cn] 构造场景深度预 pass
     *
     * @brief[en] Constructs the scene depth pre-pass
     */
    public init() {
        super(passName: "SceneDepth")
    }

    /**
     * @brief[zh-cn] 挂载到 pipeline（用于分配预 pass view id）
     *
     * @brief[en] Attaches to a pipeline (for pre-pass view id allocation)
     */
    public override func onAttach(pipeline: PreProcessingPipeline): Unit {
        this._pipeline = Some(pipeline)
    }

    /**
     * @brief[zh-cn] 在指定主视主 pass 前渲染场景线性深度并登记产物
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] scene 场景
     * @param[zh-cn] camera 该主视相机
     * @param[zh-cn] viewId 该主视 viewId
     * @param[zh-cn] width 该主视视口宽（像素）
     * @param[zh-cn] height 该主视视口高（像素）
     *
     * @brief[en] Renders scene linear depth for the given view and registers the output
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
        this._renderDepth(renderer, scene, camera, target)

        // 登记产物：主 pass 逐 draw 时由后端绑定到自定义着色器
        let samplerFlags = UInt32(GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP)
        renderer.gfxBackend().setViewPrePassTexture(viewId, SceneDepthPrePass.SAMPLER_NAME,
            SceneDepthPrePass.TEXTURE_STAGE, target.colorTex, samplerFlags)
        // bgfx 在 D3D/Vulkan/Metal 下 gl_FragCoord 为左上原点，采样屏幕 uv 需翻转 y；桌面 OpenGL 不翻转。
        let flipY = if (renderer.getRendererType().value() == GfxRendererType.OpenGL.value()) { 0.0 } else { 1.0 }
        renderer.gfxBackend().setViewPrePassVec4(viewId, SceneDepthPrePass.PARAMS_UNIFORM,
            camera.near, camera.far, flipY, 0.0)
    }

    /**
     * @brief[zh-cn] 释放所有深度 RT/FB 与几何缓存
     * @return[zh-cn] 固定返回 true
     *
     * @brief[en] Releases all depth RTs/FBs and the geometry cache
     * @return[en] Always true
     */
    public override func release(): Bool {
        if (let Some(pipeline) <- this._pipeline) {
            this._destroyAllTargets(pipeline.renderer)
            this._geom.release(pipeline.renderer)
        }
        if (let Some(u) <- this._uniforms) {
            u.release()
        }
        this._uniforms = None
        this._nearFarUniform = None
        this._program = None
        return true
    }

    // ===== 内部实现 =====

    private func _getOrCreateTarget(renderer: ThreeRenderer, viewId: UInt16, width: Int64,
        height: Int64): DepthTarget {
        let target = if (let Some(t) <- this._targets.get(viewId)) {
            t
        } else {
            let t = DepthTarget()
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
            this._destroyTarget(renderer, target)
            let flags: UInt64 = GfxTextureFlag.RT | GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP
            let colorTex = renderer.gfxBackend().createTexture2D(UInt16(width), UInt16(height), false, 1u16,
                GfxTextureFormat.RGBA16F, flags, None)
            let depthTex = renderer.gfxBackend().createTexture2D(UInt16(width), UInt16(height), false, 1u16,
                GfxTextureFormat.D24S8, flags, None)
            if (!colorTex.isValid || !depthTex.isValid) {
                @LogWarn(["SceneDepthPrePass", "create RT failed color=${colorTex.isValid} depth=${depthTex.isValid}"])
                if (colorTex.isValid) { renderer.gfxBackend().destroyTexture(colorTex) }
                if (depthTex.isValid) { renderer.gfxBackend().destroyTexture(depthTex) }
                return target
            }
            let handles = Array<GfxTextureHandle>(2, { i => if (i == 0) { colorTex } else { depthTex } })
            let fb = renderer.gfxBackend().createFrameBufferFromHandles(handles, true)
            if (!fb.isValid) {
                @LogWarn(["SceneDepthPrePass", "create frame buffer failed"])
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

    private func _renderDepth(renderer: ThreeRenderer, scene: Scene, camera: Camera, target: DepthTarget): Unit {
        let backend = renderer.gfxBackend()
        let w = UInt16(target.width)
        let h = UInt16(target.height)
        let passViewId = target.passViewId

        backend.setViewRect(passViewId, 0u16, 0u16, w, h)
        backend.setViewFrameBuffer(passViewId, target.frameBuffer)
        // 清屏 1.0（far）：与后处理深度 RT 的「无几何 = far」约定一致；归一化线性深度 [0,1]
        backend.setViewClear(passViewId, GfxClearFlag.COLOR | GfxClearFlag.DEPTH, 0xFFFFFFFFu32,
            depth: 1.0f32, stencil: 0u8)

        // 深度 FS 需要 near/far 把相机空间线性距离归一化为 [0,1]
        this._bindCameraNearFar(renderer, camera.near, camera.far)

        let viewMem = this._ensureMem(0)
        let projMem = this._ensureMem(1)
        _writeMatrix(viewMem, camera.matrixWorldInverse.elements)
        _writeMatrix(projMem, camera.projectionMatrix.elements)
        backend.setViewTransform(passViewId, viewMem, projMem)

        if (let Some(prog) <- this._resolveProgram(renderer)) {
            let layout = this._geom.ensureLayout(renderer)
            let mtxMem = this._ensureMem(2)
            let renderObjects = renderer.getSceneMeshes(scene, visibleOnly: true)
            for (ro in renderObjects) {
                // 透明几何不写入场景深度（软粒子只与不透明背景求交）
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

    /**
     * 绑定深度 FS 的 u_cameraNearFar（x=near, y=far）。
     */
    private func _bindCameraNearFar(renderer: ThreeRenderer, near: Float64, far: Float64): Unit {
        if (this._nearFarUniform.isNone()) {
            if (this._uniforms.isNone()) {
                this._uniforms = Some(ThreeRenderer.makeUniformRegistry())
            }
            let h = this._uniforms.getOrThrow().createUniform("u_cameraNearFar", GfxUniformType.Vec4)
            this._nearFarUniform = Some(h)
        }
        let mem = if (let Some(m) <- this._nearFarMem) {
            m
        } else {
            let m = PtrArray<Float32>(4i64)
            this._nearFarMem = Some(m)
            m
        }
        mem.set(0, Float32(near))
        mem.set(1, Float32(far))
        mem.set(2, 0.0)
        mem.set(3, 0.0)
        renderer.gfxBackend().setUniform(this._nearFarUniform.getOrThrow(), mem, num: 1u16)
    }

    private func _resolveProgram(renderer: ThreeRenderer): Option<GfxProgramHandle> {        if (this._program.isNone()) {
            if (let Some(p) <- PreProcessingShaders.get("scenedepth")) {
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
            @LogWarn(["SceneDepthPrePass", "scenedepth program compile failed"])
            return None
        }
        return Some(sp.gfxProgramHandle)
    }

    private func _ensureMem(slot: Int64): PtrArray<Float32> {
        if (slot == 0) {
            if (let Some(m) <- this._viewMem) {
                return m
            }
            let m = PtrArray<Float32>(16i64)
            this._viewMem = Some(m)
            return m
        }
        if (slot == 1) {
            if (let Some(m) <- this._projMem) {
                return m
            }
            let m = PtrArray<Float32>(16i64)
            this._projMem = Some(m)
            return m
        }
        if (let Some(m) <- this._mtxMem) {
            return m
        }
        let m = PtrArray<Float32>(16i64)
        this._mtxMem = Some(m)
        return m
    }

    private func _destroyTarget(renderer: ThreeRenderer, target: DepthTarget): Unit {
        if (target.frameBuffer.isValid) {
            // destroyHandles=true 时纹理随 FB 一并销毁
            renderer.gfxBackend().destroyFrameBuffer(target.frameBuffer)
            target.frameBuffer = GfxFrameBufferHandle.INVALID
        }
        target.colorTex = GfxTextureHandle.INVALID
        target.width = 0
        target.height = 0
    }

    private func _destroyAllTargets(renderer: ThreeRenderer): Unit {
        for ((_, t) in this._targets) {
            this._destroyTarget(renderer, t)
        }
        this._targets.clear()
    }
}

/**
 * 把 16 个 Float64 矩阵元素写成 Float32 到上传缓冲。
 */
func _writeMatrix(dst: PtrArray<Float32>, values: Array<Float64>): Unit {
    for (i in 0..16) {
        dst.set(i, Float32(values[i]))
    }
}
