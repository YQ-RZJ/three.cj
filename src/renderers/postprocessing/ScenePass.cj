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
 * @file[zh-cn] ScenePass 基础 3D 场景后处理 pass 基类
 * @brief[zh-cn] 统一 3D 场景预渲染（法线/深度/几何 mask 捕获）的共享基类
 * @explain[zh-cn] 后处理目录中大量 pass（SSAO/SAO/GTAO/SSR/Bokeh/RenderPixelated/Outline/Mask）
 *         都需要把场景几何体以自建 VB/IB/layout + 自定义 shader 的方式预渲染到内部 RT。
 *         此前每个 pass 各自复制一份几何缓存、法线 pass、深度 pass、view transform
 *         与 RT 创建/销毁代码，既膨胀维护面，也导致同一语义的实现漂移
 *         （例如法线 RT 的 clear 颜色在不同 pass 中编码不一致）。
 *         本基类把这类"3D 渲染基础 pass"收敛为一份可复用实现：
 *         - 几何缓存：SceneGeometryCache（按 BufferGeometry.id 缓存 VB/IB/layout）
 *         - 基础捕获 pass：renderSceneNormals / renderSceneDepth / renderSceneMeshes
 *         - 视图准备：beginScenePass / setViewTransform
 *         - RT 生命周期：createColorRT / createDepthRT / createFrameBuffer /
 *           createFrameBufferWithDepth / destroyTexture / destroyFrameBuffer
 *         - 释放：releaseSceneResources（几何缓存 + 本 pass uniform 缓存）
 *         派生 pass 只需保留自身特有的计算 pass 与参数，不再重复基础渲染逻辑。
 *
 * @file[en] ScenePass base post-processing pass for 3D scenes
 * @brief[en] Shared base class for unified 3D scene pre-rendering (normal/depth/geometry-mask capture)
 * @explain[en] Many passes in the post-processing directory (SSAO/SAO/GTAO/SSR/Bokeh/RenderPixelated/
 *         Outline/Mask) pre-render scene geometry into internal RTs with self-built VB/IB/layout and
 *         custom shaders. Each used to copy its own geometry cache, normal pass, depth pass, view
 *         transform and RT create/destroy code, inflating the maintenance surface and letting the
 *         same semantics drift apart (for example, the normal RT clear color was encoded
 *         inconsistently across passes). This base class folds such "basic 3D rendering passes"
 *         into one reusable implementation:
 *         - Geometry cache: SceneGeometryCache (VB/IB/layout cached per BufferGeometry.id)
 *         - Basic capture passes: renderSceneNormals / renderSceneDepth / renderSceneMeshes
 *         - View preparation: beginScenePass / setViewTransform
 *         - RT lifecycle: createColorRT / createDepthRT / createFrameBuffer /
 *           createFrameBufferWithDepth / destroyTexture / destroyFrameBuffer
 *         - Release: releaseSceneResources (geometry cache + this pass's uniform cache)
 *         Derived passes keep only their own compute passes and parameters.
 *
 * @package three.renderers.postprocessing
 */
package three.renderers.postprocessing

import three.renderers._gfx.*
import three.renderers.preprocessing.PassUtils
import three.renderers.common.*
import three.renderers.buffer.*
import three.renderers.geometry.*
import three.renderers.cameras.*
import three.scene.scenegraph.Scene
import three.renderers.ThreeRenderer
import three.utils.memory.PtrArray
import three.utils.log.*
import three.utils.log.macros.*
import std.collection.*

/**
 * @brief[zh-cn] 场景几何体 GPU 缓冲缓存
 * @explain[zh-cn] 以 BufferGeometry.id 为键缓存自建顶点/索引缓冲，并持有一份共享顶点布局：
 *         position(3) + normal(3) + color(4) + uv(2)（每顶点 12 个 float）。
 *         同一 pass 的多次场景捕获 pass（法线/深度/金属度/…）共用同一份缓冲，
 *         避免逐 pass 重复上传几何体。
 *
 * @brief[en] Scene geometry GPU buffer cache
 * @explain[en] Caches self-built vertex/index buffers keyed by BufferGeometry.id and holds one shared
 *         vertex layout: position(3) + normal(3) + color(4) + uv(2) (12 floats per vertex).
 *         All scene capture passes of the same pass (normal/depth/metalness/...) share the same
 *         buffers, avoiding per-pass geometry re-upload.
 */
internal class SceneGeometryCache {
    /**
     * @brief[zh-cn] 顶点缓冲缓存（geometry.id → VB）
     *
     * @brief[en] Vertex buffer cache (geometry.id → VB)
     */
    private var _vbCache: HashMap<Int64, GfxVertexBufferHandle> = HashMap<Int64, GfxVertexBufferHandle>()

    /**
     * @brief[zh-cn] 索引缓冲缓存（geometry.id → IB）
     *
     * @brief[en] Index buffer cache (geometry.id → IB)
     */
    private var _ibCache: HashMap<Int64, GfxIndexBufferHandle> = HashMap<Int64, GfxIndexBufferHandle>()

    /**
     * @brief[zh-cn] 共享顶点布局句柄（懒创建）
     *
     * @brief[en] Shared vertex layout handle (lazily created)
     */
    private var _layout: Option<GfxVertexLayoutHandle> = None

    /**
     * @brief[zh-cn] 按需创建并缓存共享顶点布局
     * @param[zh-cn] renderer 渲染器
     * @return[zh-cn] 顶点布局句柄
     *
     * @brief[en] Creates and caches the shared vertex layout on demand
     * @param[en] renderer Renderer
     * @return[en] Vertex layout handle
     */
    func ensureLayout(renderer: ThreeRenderer): GfxVertexLayoutHandle {
        if (let Some(lh) <- this._layout) {
            return lh
        }
        let list = ArrayList<GfxAttributeDesc>()
        list.add(GfxAttributeDesc(GfxAttrib.Position, 3u8, GfxAttribType.Float, normalized: false, asInt: false))
        list.add(GfxAttributeDesc(GfxAttrib.Normal, 3u8, GfxAttribType.Float, normalized: true, asInt: false))
        list.add(GfxAttributeDesc(GfxAttrib.Color0, 4u8, GfxAttribType.Float, normalized: false, asInt: false))
        list.add(GfxAttributeDesc(GfxAttrib.TexCoord0, 2u8, GfxAttribType.Float, normalized: false, asInt: false))
        let handle = renderer.backend.createVertexLayout(list.toArray())
        this._layout = Some(handle)
        return handle
    }

    /**
     * @brief[zh-cn] 创建/复用几何体的顶点缓冲
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] geom 源几何体
     * @return[zh-cn] 顶点缓冲句柄；几何体无 position 属性时返回无效句柄
     *
     * @brief[en] Creates or reuses the vertex buffer of a geometry
     * @param[en] renderer Renderer
     * @param[en] geom Source geometry
     * @return[en] Vertex buffer handle; invalid when the geometry has no position attribute
     */
    func vertexBuffer(renderer: ThreeRenderer, geom: BufferGeometry): GfxVertexBufferHandle {
        let geomId = geom.id
        if (let Some(vb) <- this._vbCache.get(geomId)) {
            return vb
        }
        let posAttrOpt = geom.getAttribute("position")
        if (let Some(pos) <- posAttrOpt) {
            let vc = pos.count
            if (vc == 0) { return GfxVertexBufferHandle.INVALID }
            // position(3) + normal(3) + color(4) + uv(2) = 每顶点 12 floats
            let vertStride: Int64 = 12
            let totalFloats = vc * vertStride
            let data = Array<Float64>(totalFloats, { _ => 0.0 })
            let normAttrOpt = geom.getAttribute("normal")
            let colAttrOpt = geom.getAttribute("color")
            let uvAttrOpt = geom.getAttribute("uv")
            for (vi in 0..vc) {
                let base = vi * vertStride
                data[base] = pos.getX(vi)
                data[base + 1] = pos.getY(vi)
                data[base + 2] = pos.getZ(vi)
                if (let Some(na) <- normAttrOpt) {
                    data[base + 3] = na.getX(vi)
                    data[base + 4] = na.getY(vi)
                    data[base + 5] = na.getZ(vi)
                } else {
                    data[base + 5] = 1.0
                }
                if (let Some(ca) <- colAttrOpt) {
                    data[base + 6] = ca.getX(vi)
                    data[base + 7] = ca.getY(vi)
                    data[base + 8] = ca.getZ(vi)
                    data[base + 9] = if (ca.itemSize > 3) { ca.getW(vi) } else { 1.0 }
                } else {
                    for (j in 0..4) {
                        data[base + 6 + j] = 1.0
                    }
                }
                if (let Some(ua) <- uvAttrOpt) {
                    data[base + 10] = ua.getX(vi)
                    data[base + 11] = ua.getY(vi)
                }
            }
            let mem = PtrArray<UInt8>(Int64(totalFloats * 4))
            PassUtils.writeFloatsToBytes(mem, data, totalFloats)
            let layout = this.ensureLayout(renderer)
            let handle = renderer.backend.createVertexBuffer(layout, mem, 0u16)
            this._vbCache.add(geomId, handle)
            return handle
        } else {
            return GfxVertexBufferHandle.INVALID
        }
    }

    /**
     * @brief[zh-cn] 创建/复用几何体的索引缓冲
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] geom 源几何体
     * @return[zh-cn] 索引缓冲句柄；几何体无索引时返回无效句柄
     *
     * @brief[en] Creates or reuses the index buffer of a geometry
     * @param[en] renderer Renderer
     * @param[en] geom Source geometry
     * @return[en] Index buffer handle; invalid when the geometry has no index
     */
    func indexBuffer(renderer: ThreeRenderer, geom: BufferGeometry): GfxIndexBufferHandle {
        let geomId = geom.id
        if (let Some(ib) <- this._ibCache.get(geomId)) {
            return ib
        }
        if (let Some(idxAttr) <- geom.index) {
            let count = idxAttr.count
            if (count == 0) { return GfxIndexBufferHandle.INVALID }
            let idxData = Array<UInt16>(count, { i => UInt16(idxAttr.getX(i)) })
            let mem = PtrArray<UInt8>(Int64(count * 2))
            PassUtils.writeUInt16Bytes(mem, idxData, count)
            let handle = renderer.backend.createIndexBuffer(mem, 0u16)
            this._ibCache.add(geomId, handle)
            return handle
        } else {
            return GfxIndexBufferHandle.INVALID
        }
    }

    /**
     * @brief[zh-cn] 释放全部缓存的 GPU 缓冲（幂等）
     * @param[zh-cn] renderer 渲染器
     *
     * @brief[en] Releases every cached GPU buffer (idempotent)
     * @param[en] renderer Renderer
     */
    func release(renderer: ThreeRenderer): Unit {
        for ((_, vb) in this._vbCache) {
            renderer.backend.destroyVertexBuffer(vb)
        }
        for ((_, ib) in this._ibCache) {
            renderer.backend.destroyIndexBuffer(ib)
        }
        if (let Some(lh) <- this._layout) {
            renderer.backend.destroyVertexLayout(lh)
            this._layout = None
        }
        this._vbCache.clear()
        this._ibCache.clear()
    }
}

/**
 * @brief[zh-cn] 基础 3D 场景后处理 pass 基类
 * @explain[zh-cn] 为需要把场景几何体预渲染到内部 RT 的后处理 pass 提供统一实现：
 *         场景/相机与 RT 尺寸状态、几何缓冲缓存、法线/深度/通用几何捕获 pass、
 *         view/proj 变换、RT 创建与销毁。派生 pass 只需把自己的计算 pass
 *         （SSAO/GTAO/SAO/SSR/bokeh/blur/output…）叠加在这些基础 pass 之上。
 *
 * @brief[en] Base post-processing pass for 3D scenes
 * @explain[en] Provides a unified implementation for passes that pre-render scene geometry into
 *         internal RTs: scene/camera and RT size state, geometry buffer cache, normal/depth/generic
 *         geometry capture passes, view/proj transforms, and RT creation/destruction. Derived
 *         passes only add their own compute passes (SSAO/GTAO/SAO/SSR/bokeh/blur/output...) on top
 *         of these basic passes.
 */
public open class ScenePass <: Pass {
    /**
     * @brief[zh-cn] 待渲染场景
     *
     * @brief[en] Scene to render
     */
    protected var _scene: Scene

    /**
     * @brief[zh-cn] 待渲染相机
     *
     * @brief[en] Camera to render with
     */
    protected var _camera: Camera

    /**
     * @brief[zh-cn] 内部 RT 宽（像素）
     *
     * @brief[en] Internal RT width (pixels)
     */
    protected var _width: Int64 = 0

    /**
     * @brief[zh-cn] 内部 RT 高（像素）
     *
     * @brief[en] Internal RT height (pixels)
     */
    protected var _height: Int64 = 0

    /**
     * @brief[zh-cn] 最近一次 render 注入的渲染器
     * @explain[zh-cn] setSize / release 早于 render 时可能为 None，GPU 资源操作据此判断是否可执行。
     *
     * @brief[en] Renderer injected by the latest render call
     * @explain[en] May be None when setSize / release run before render; GPU resource operations use it
     *         as the availability gate.
     */
    protected var _renderer: Option<ThreeRenderer> = None

    /**
     * @brief[zh-cn] 场景几何体缓冲缓存（本 pass 私有）
     *
     * @brief[en] Scene geometry buffer cache (private to this pass)
     */
    private let _geometryCache: SceneGeometryCache = SceneGeometryCache()

    /**
     * @brief[zh-cn] view 空间法线矩阵暂存（12 floats，逐对象写入后立即消费）
     *
     * @brief[en] View-space normal matrix scratch (12 floats, written per object and consumed immediately)
     */
    private let _normalMatrixScratch: Array<Float64> = Array<Float64>(12, { _ => 0.0 })

    /**
     * @brief[zh-cn] view 矩阵上传缓冲（64 字节，跨帧复用）
     *
     * @brief[en] View matrix upload buffer (64 bytes, reused across frames)
     */
    private var _viewMem: Option<PtrArray<Float32>> = None

    /**
     * @brief[zh-cn] proj 矩阵上传缓冲（64 字节，跨帧复用）
     *
     * @brief[en] Projection matrix upload buffer (64 bytes, reused across frames)
     */
    private var _projMem: Option<PtrArray<Float32>> = None

    /**
     * @brief[zh-cn] 构造场景基础 pass
     * @param[zh-cn] scene 待渲染场景
     * @param[zh-cn] camera 待渲染相机
     *
     * @brief[en] Constructs the scene base pass
     * @param[en] scene Scene to render
     * @param[en] camera Camera to render with
     */
    public init(scene: Scene, camera: Camera) {
        super()
        this._scene = scene
        this._camera = camera
    }

    /**
     * @brief[zh-cn] 待渲染场景
     *
     * @brief[en] Scene to render
     */
    public mut prop scene: Scene {
        get() {
            this._scene
        }
        set(v) {
            this._scene = v
        }
    }

    /**
     * @brief[zh-cn] 待渲染相机
     *
     * @brief[en] Camera to render with
     */
    public mut prop camera: Camera {
        get() {
            this._camera
        }
        set(v) {
            this._camera = v
        }
    }

    /**
     * @brief[zh-cn] 内部 RT 宽（像素）
     *
     * @brief[en] Internal RT width (pixels)
     */
    public prop renderWidth: Int64 {
        get() {
            this._width
        }
    }

    /**
     * @brief[zh-cn] 内部 RT 高（像素）
     *
     * @brief[en] Internal RT height (pixels)
     */
    public prop renderHeight: Int64 {
        get() {
            this._height
        }
    }

    /**
     * @brief[zh-cn] 记录内部 RT 尺寸
     * @param[zh-cn] width 宽（像素）
     * @param[zh-cn] height 高（像素）
     * @explain[zh-cn] 派生 pass 覆写时应先销毁旧 RT，再调用本方法记录新尺寸。
     *
     * @brief[en] Records the internal RT size
     * @param[en] width Width (pixels)
     * @param[en] height Height (pixels)
     * @explain[en] Overriding passes should destroy their old RTs first, then call this to record the
     *         new size.
     */
    public open override func setSize(width: Int64, height: Int64): Unit {
        this._width = width
        this._height = height
    }

    /**
     * @brief[zh-cn] 首次渲染时以渲染器尺寸兜底内部 RT 尺寸
     * @param[zh-cn] renderer 渲染器
     * @explain[zh-cn] composer.setSize 通常已转发尺寸，此处仅防御 setSize 未被调用的情况。
     *
     * @brief[en] Falls back to the renderer size when the internal RT size is still unset
     * @param[en] renderer Renderer
     * @explain[en] composer.setSize normally forwards the size; this only guards the case where setSize
     *         was never called.
     */
    protected func ensureRenderSize(renderer: ThreeRenderer): Unit {
        if (this._width <= 0 || this._height <= 0) {
            this._width = Int64(renderer.width)
            this._height = Int64(renderer.height)
        }
    }

    /**
     * @brief[zh-cn] 取（并缓存）共享场景顶点布局
     * @param[zh-cn] renderer 渲染器
     * @return[zh-cn] 顶点布局句柄
     *
     * @brief[en] Returns (and caches) the shared scene vertex layout
     * @param[en] renderer Renderer
     * @return[en] Vertex layout handle
     */
    protected func ensureSceneLayout(renderer: ThreeRenderer): GfxVertexLayoutHandle {
        return this._geometryCache.ensureLayout(renderer)
    }

    /**
     * @brief[zh-cn] 取（并缓存）几何体顶点缓冲
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] geom 源几何体
     * @return[zh-cn] 顶点缓冲句柄
     *
     * @brief[en] Returns (and caches) the vertex buffer of a geometry
     * @param[en] renderer Renderer
     * @param[en] geom Source geometry
     * @return[en] Vertex buffer handle
     */
    protected func sceneVertexBuffer(renderer: ThreeRenderer, geom: BufferGeometry): GfxVertexBufferHandle {
        return this._geometryCache.vertexBuffer(renderer, geom)
    }

    /**
     * @brief[zh-cn] 取（并缓存）几何体索引缓冲
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] geom 源几何体
     * @return[zh-cn] 索引缓冲句柄
     *
     * @brief[en] Returns (and caches) the index buffer of a geometry
     * @param[en] renderer Renderer
     * @param[en] geom Source geometry
     * @return[en] Index buffer handle
     */
    protected func sceneIndexBuffer(renderer: ThreeRenderer, geom: BufferGeometry): GfxIndexBufferHandle {
        return this._geometryCache.indexBuffer(renderer, geom)
    }

    /**
     * @brief[zh-cn] 设置指定 view 的相机 view/proj 变换
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] viewId view id
     * @explain[zh-cn] 复用两块上传缓冲（槽位 12/13），跨帧不重新分配。
     *
     * @brief[en] Sets the camera view/proj transform of a view
     * @param[en] renderer Renderer
     * @param[en] viewId The view id
     * @explain[en] Reuses two upload buffers (slots 12/13) instead of allocating per frame.
     */
    protected func setViewTransform(renderer: ThreeRenderer, viewId: UInt16): Unit {
        this.setViewTransformFor(renderer, viewId, this._camera)
    }

    /**
     * @brief[zh-cn] 用指定相机设置 view 的 view/proj 变换
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] viewId view id
     * @param[zh-cn] camera 提供矩阵的相机（可为镜像虚拟相机）
     *
     * @brief[en] Sets the view/proj transform of a view using the given camera
     * @param[en] renderer Renderer
     * @param[en] viewId The view id
     * @param[en] camera Camera providing the matrices (may be a mirrored virtual camera)
     */
    protected func setViewTransformFor(renderer: ThreeRenderer, viewId: UInt16, camera: Camera): Unit {
        let viewMem = this._uploadMem(12, 64u32)
        let projMem = this._uploadMem(13, 64u32)
        PassUtils.writeFloats(viewMem, camera.matrixWorldInverse.elements, 16)
        PassUtils.writeFloats(projMem, camera.projectionMatrix.elements, 16)
        renderer.backend.setViewTransform(viewId, viewMem, projMem)
    }

    /**
     * @brief[zh-cn] 准备一次场景捕获 pass 的 view 状态（视口 + 渲染目标 + view/proj 变换 + 清屏）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] viewId view id
     * @param[zh-cn] targetFB 目标 frame buffer
     * @param[zh-cn] clearColor 清屏颜色（ABGR 编码）
     * @param[zh-cn] width 视口宽（像素）
     * @param[zh-cn] height 视口高（像素）
     *
     * @brief[en] Prepares the view state of a scene capture pass (viewport + target + view/proj + clear)
     * @param[en] renderer Renderer
     * @param[en] viewId The view id
     * @param[en] targetFB Target frame buffer
     * @param[en] clearColor Clear color (ABGR encoded)
     * @param[en] width Viewport width (pixels)
     * @param[en] height Viewport height (pixels)
     */
    protected func beginScenePass(
        renderer: ThreeRenderer,
        viewId: UInt16,
        targetFB: GfxFrameBufferHandle,
        clearColor: UInt32,
        width: Int64,
        height: Int64
    ): Unit {
        this.setViewport(renderer, viewId, 0u16, 0u16, UInt16(width), UInt16(height))
        this.setRenderTarget(renderer, viewId, targetFB)
        this.setViewTransform(renderer, viewId)
        this.clearRenderTarget(renderer, viewId, GfxClearFlag.COLOR | GfxClearFlag.DEPTH, clearColor,
            depth: 1.0f32, stencil: 0u8)
    }

    /**
     * @brief[zh-cn] 取预处理 pass 已登记的共享纹理（供后处理复用，避免重复采集）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] samplerName 预 pass 登记时的 sampler 名（如 "s_sceneDepth"）
     * @param[zh-cn] viewId 主视 viewId（默认取 renderer.getRenderViewId()）
     * @return[zh-cn] 已登记的纹理句柄；未登记返回 None
     * @explain[zh-cn] 预 pass 通过 IRenderBackend.setViewPrePassTexture 登记产物；
     *          后处理 pass 用本方法直接复用，跳过自己的几何采集时需确保编码语义一致。
     *
     * @brief[en] Gets a shared texture registered by a pre-processing pass (for reuse, avoiding duplicate collection)
     * @param[en] renderer Renderer
     * @param[en] samplerName Sampler name used at registration (e.g. "s_sceneDepth")
     * @param[en] viewId Main view id (defaults to renderer.getRenderViewId())
     * @return[en] The registered texture handle; None when not registered
     * @explain[en] Pre-passes register outputs via IRenderBackend.setViewPrePassTexture; post passes reuse
     *          them here. Skipping one's own geometry capture requires identical encoding semantics.
     */
    protected func tryGetSharedPrePassTexture(renderer: ThreeRenderer, samplerName: String,
        viewId!: Option<UInt16> = None): Option<GfxTextureHandle> {
        let vid = if (let Some(v) <- viewId) { v } else { renderer.getRenderViewId() }
        return renderer.gfxBackend().getViewPrePassTexture(vid, samplerName)
    }

    /**
     * @brief[zh-cn] 取预处理 pass 已登记的共享场景深度纹理
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] viewId 主视 viewId（默认取 renderer.getRenderViewId()）
     * @return[zh-cn] 场景深度纹理；未登记返回 None
     *
     * @brief[en] Gets the shared scene-depth texture registered by the pre-processing pass
     * @param[en] renderer Renderer
     * @param[en] viewId Main view id (defaults to renderer.getRenderViewId())
     * @return[en] Scene-depth texture; None when not registered
     */
    protected func tryGetSharedSceneDepth(renderer: ThreeRenderer,
        viewId!: Option<UInt16> = None): Option<GfxTextureHandle> {
        return this.tryGetSharedPrePassTexture(renderer, "s_sceneDepth", viewId: viewId)
    }

    /**
     * @brief[zh-cn] 取预处理 pass 已登记的共享 vec4 参数（如 "u_sceneDepthParams"）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] uniformName 预 pass 登记时的 uniform 名
     * @param[zh-cn] viewId 主视 viewId（默认取 renderer.getRenderViewId()）
     * @return[zh-cn] 四分量值；未登记返回 None
     *
     * @brief[en] Gets shared vec4 params registered by a pre-processing pass (e.g. "u_sceneDepthParams")
     * @param[en] renderer Renderer
     * @param[en] uniformName Uniform name used at registration
     * @param[en] viewId Main view id (defaults to renderer.getRenderViewId())
     * @return[en] The four components; None when not registered
     */
    protected func tryGetSharedPrePassVec4(renderer: ThreeRenderer, uniformName: String,
        viewId!: Option<UInt16> = None): Option<(Float64, Float64, Float64, Float64)> {
        let vid = if (let Some(v) <- viewId) { v } else { renderer.getRenderViewId() }
        return renderer.gfxBackend().getViewPrePassVec4(vid, uniformName)
    }

    /**
     * @brief[zh-cn] 绑定一个场景网格（模型变换 + 顶点/索引缓冲）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] ro 场景渲染对象
     * @param[zh-cn] layout 共享顶点布局
     * @return[zh-cn] 是否绑定成功（几何体无顶点缓冲时返回 false）
     * @explain[zh-cn] 只做绑定，不提交、也不设置任何 uniform，便于派生 pass 在绑定与提交之间
     *         写入自己的逐对象 uniform。
     *
     * @brief[en] Binds one scene mesh (model transform + vertex/index buffers)
     * @param[en] renderer Renderer
     * @param[en] ro Scene render object
     * @param[en] layout Shared vertex layout
     * @return[en] Whether the binding succeeded (false when the geometry has no vertex buffer)
     * @explain[en] Only binds; neither submits nor sets any uniform, so derived passes can write their
     *         own per-object uniforms between binding and submission.
     */
    protected func bindSceneMesh(
        renderer: ThreeRenderer,
        ro: RenderObject,
        layout: GfxVertexLayoutHandle
    ): Bool {
        let vb = this.sceneVertexBuffer(renderer, ro.geometry)
        if (!vb.isValid) {
            return false
        }
        let mtxMem = this._uploadMem(0, 64u32)
        PassUtils.writeFloats(mtxMem, ro.worldMatrix.elements, 16)
        renderer.backend.setTransform(mtxMem, num: 1u16)
        renderer.backend.setVertexBufferWithLayout(0u8, vb, layout, startVertex: 0u32, numVertices: 0xFFFFFFFFu32)
        let ib = this.sceneIndexBuffer(renderer, ro.geometry)
        if (ib.isValid) {
            renderer.backend.setIndexBuffer(ib, firstIndex: 0u32, numIndices: 0xFFFFFFFFu32)
        }
        return true
    }

    /**
     * @brief[zh-cn] 以指定 program 渲染场景全部网格（不做视口/清屏，调用方需先 beginScenePass）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] viewId view id
     * @param[zh-cn] prog 已编译 program
     * @param[zh-cn] withNormalMatrix 是否逐对象写入 u_normalMatrix（法线 pass 用）与 u_opacity
     * @param[zh-cn] visibleOnly 是否只渲染可见对象
     *
     * @brief[en] Renders every scene mesh with the given program (no viewport/clear; call beginScenePass first)
     * @param[en] renderer Renderer
     * @param[en] viewId The view id
     * @param[en] prog Compiled program
     * @param[en] withNormalMatrix Whether to write u_normalMatrix per object (normal pass) plus u_opacity
     * @param[en] visibleOnly Whether to render visible objects only
     */
    protected func renderSceneMeshes(
        renderer: ThreeRenderer,
        viewId: UInt16,
        prog: GfxProgramHandle,
        withNormalMatrix!: Bool = false,
        visibleOnly!: Bool = false
    ): Unit {
        let layout = this.ensureSceneLayout(renderer)
        let renderObjects = renderer.getSceneMeshes(this._scene, visibleOnly: visibleOnly)
        let viewMtx = this._camera.matrixWorldInverse.elements
        let mtxArrScratch = this._normalMatrixScratch
        let nmMem = this._uploadMem(1, 48u32)
        var submitCnt: Int64 = 0
        if (withNormalMatrix) {
            // 不变量 uniform（循环外提交一次）
            let uOpacity = this._cachedUniform("u_opacity", GfxUniformType.Vec4)
            this._setVec4Uniform(renderer, uOpacity, 2, 1.0, 1.0, 1.0, 1.0)
        }
        for (ro in renderObjects) {
            if (!this.bindSceneMesh(renderer, ro, layout)) {
                continue
            }
            if (withNormalMatrix) {
                // u_normalMatrix = mat3(view) × mat3(model)（紧凑 9 floats：PostProcessingShaders
                // 自定义 shader 的 mat3 uniform 按每列不 pad 到 vec4 的方式读取）
                let mtxArr = ro.worldMatrix.elements
                for (c in 0..3) {
                    for (r in 0..3) {
                        var acc = 0.0
                        for (k in 0..3) {
                            acc += viewMtx[k * 4 + r] * mtxArr[c * 4 + k]
                        }
                        mtxArrScratch[c * 3 + r] = acc
                    }
                }
                let uNormalMat = this._cachedUniform("u_normalMatrix", GfxUniformType.Mat3)
                PassUtils.writeFloats(nmMem, mtxArrScratch, 12)
                this.setUniform(renderer, uNormalMat, nmMem, num: 1u16)
            }
            renderer.backend.setState(GfxState.WRITE_RGB | GfxState.WRITE_A | GfxState.WRITE_Z |
                                      GfxState.DEPTH_TEST_LESS | GfxState.FRONT_CCW, rgba: 0x00000000u32)
            renderer.backend.submit(viewId, prog, depth: 0u32, blend: 0xFFu8)
            submitCnt += 1
        }
        @LogTrace(["ScenePass", "scene meshes submitted=${submitCnt} view=${viewId}"])
    }

    /**
     * @brief[zh-cn] 解析并编译后处理 shader（未注册或编译失败返回 None）
     * @param[zh-cn] shaderName shader 注册名
     * @param[zh-cn] tag 日志标签
     * @return[zh-cn] 可用的 program 句柄
     *
     * @brief[en] Resolves and compiles a post-processing shader (None when unregistered or failed)
     * @param[en] shaderName Shader registration name
     * @param[en] tag Log tag
     * @return[en] A usable program handle
     */
    protected func resolveSceneProgram(shaderName: String, tag!: String = "ScenePass"): Option<GfxProgramHandle> {
        if (let Some(sp) <- PostProcessingShaders.get(shaderName)) {
            if (!sp.gfxProgramHandle.isValid) {
                sp.compile()
            }
            let prog = sp.gfxProgramHandle
            if (!prog.isValid) {
                @LogTrace([tag, shaderName + " program compile FAILED"])
                return None
            }
            return Some(prog)
        }
        @LogTrace([tag, shaderName + " shader NOT REGISTERED in PostProcessingShaders"])
        return None
    }

    /**
     * @brief[zh-cn] 基础 pass：把场景法线渲染到目标 RT（0.5+0.5 编码 view 空间法线）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] viewId view id
     * @param[zh-cn] targetFB 目标 frame buffer
     * @param[zh-cn] clearColor 清屏颜色（默认 RGBA=(0.5,0.5,1.0)：view 空间 +Z 法线）
     * @param[zh-cn] visibleOnly 是否只渲染可见对象
     * @param[zh-cn] withNormalMatrix 是否逐对象写入 u_normalMatrix 与 u_opacity
     * @param[zh-cn] width 视口宽（0 表示使用内部 RT 宽）
     * @param[zh-cn] height 视口高（0 表示使用内部 RT 高）
     * @param[zh-cn] tag 日志标签
     *
     * @brief[en] Basic pass: renders scene normals into the target RT (view-space normals encoded 0.5+0.5)
     * @param[en] renderer Renderer
     * @param[en] viewId The view id
     * @param[en] targetFB Target frame buffer
     * @param[en] clearColor Clear color (default RGBA=(0.5,0.5,1.0): view-space +Z normal)
     * @param[en] visibleOnly Whether to render visible objects only
     * @param[en] withNormalMatrix Whether to write u_normalMatrix and u_opacity per object
     * @param[en] width Viewport width (0 uses the internal RT width)
     * @param[en] height Viewport height (0 uses the internal RT height)
     * @param[en] tag Log tag
     */
    protected func renderSceneNormals(
        renderer: ThreeRenderer,
        viewId: UInt16,
        targetFB: GfxFrameBufferHandle,
        clearColor!: UInt32 = 0x00FF8080u32,
        visibleOnly!: Bool = false,
        withNormalMatrix!: Bool = true,
        width!: Int64 = 0,
        height!: Int64 = 0,
        tag!: String = "ScenePass"
    ): Unit {
        let w = if (width > 0) { width } else { this._width }
        let h = if (height > 0) { height } else { this._height }
        this.beginScenePass(renderer, viewId, targetFB, clearColor, w, h)
        if (let Some(prog) <- this.resolveSceneProgram("normal", tag: tag)) {
            this.renderSceneMeshes(renderer, viewId, prog, withNormalMatrix: withNormalMatrix, visibleOnly: visibleOnly)
        }
    }

    /**
     * @brief[zh-cn] 基础 pass：把场景深度渲染到目标 RT（颜色 attachment 写深度）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] viewId view id
     * @param[zh-cn] targetFB 目标 frame buffer
     * @param[zh-cn] shaderName 深度 shader 注册名（aodepth/ssaodepth/bokeh_depth 等）
     * @param[zh-cn] clearColor 清屏颜色（默认白色：NDC 深度 1.0 = far）
     * @param[zh-cn] visibleOnly 是否只渲染可见对象
     * @param[zh-cn] width 视口宽（0 表示使用内部 RT 宽）
     * @param[zh-cn] height 视口高（0 表示使用内部 RT 高）
     * @param[zh-cn] tag 日志标签
     *
     * @brief[en] Basic pass: renders scene depth into the target RT (depth written to the color attachment)
     * @param[en] renderer Renderer
     * @param[en] viewId The view id
     * @param[en] targetFB Target frame buffer
     * @param[en] shaderName Depth shader registration name (aodepth/ssaodepth/bokeh_depth etc.)
     * @param[en] clearColor Clear color (default white: NDC depth 1.0 = far)
     * @param[en] visibleOnly Whether to render visible objects only
     * @param[en] width Viewport width (0 uses the internal RT width)
     * @param[en] height Viewport height (0 uses the internal RT height)
     * @param[en] tag Log tag
     */
    protected func renderSceneDepth(
        renderer: ThreeRenderer,
        viewId: UInt16,
        targetFB: GfxFrameBufferHandle,
        shaderName!: String = "aodepth",
        clearColor!: UInt32 = 0xFFFFFFFFu32,
        visibleOnly!: Bool = false,
        width!: Int64 = 0,
        height!: Int64 = 0,
        tag!: String = "ScenePass"
    ): Unit {
        let w = if (width > 0) { width } else { this._width }
        let h = if (height > 0) { height } else { this._height }
        this.beginScenePass(renderer, viewId, targetFB, clearColor, w, h)
        // ssaodepth 等线性深度 shader 依据 u_cameraNearFar 反投影；其它深度 shader 声明该
        // uniform 时同样可用，未声明时 bgfx 忽略，故统一提交。
        let uNearFar = this._cachedUniform("u_cameraNearFar", GfxUniformType.Vec4)
        this._setVec2Uniform(renderer, uNearFar, 3, this._camera.near, this._camera.far)
        if (let Some(prog) <- this.resolveSceneProgram(shaderName, tag: tag)) {
            this.renderSceneMeshes(renderer, viewId, prog, visibleOnly: visibleOnly)
        }
    }

    /**
     * @brief[zh-cn] 创建 2D 渲染目标纹理（RT + U/V clamp 采样）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] format 纹理格式
     * @param[zh-cn] flags 纹理标志位（默认 RT | U/V clamp）
     * @param[zh-cn] width 宽（0 表示使用内部 RT 宽）
     * @param[zh-cn] height 高（0 表示使用内部 RT 高）
     * @return[zh-cn] 纹理句柄
     *
     * @brief[en] Creates a 2D render-target texture (RT + U/V clamp sampling)
     * @param[en] renderer Renderer
     * @param[en] format Texture format
     * @param[en] flags Texture flags (default RT | U/V clamp)
     * @param[en] width Width (0 uses the internal RT width)
     * @param[en] height Height (0 uses the internal RT height)
     * @return[en] Texture handle
     */
    protected func createColorRT(
        renderer: ThreeRenderer,
        format: GfxTextureFormat,
        flags!: UInt64 = GfxTextureFlag.RT | GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP,
        width!: Int64 = 0,
        height!: Int64 = 0
    ): GfxTextureHandle {
        let w = if (width > 0) { width } else { this._width }
        let h = if (height > 0) { height } else { this._height }
        return renderer.backend.createTexture2D(UInt16(w), UInt16(h), false, 1u16, format, flags, None)
    }

    /**
     * @brief[zh-cn] 创建深度附件纹理（D24S8）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] flags 纹理标志位（默认 RT | U/V clamp）
     * @param[zh-cn] width 宽（0 表示使用内部 RT 宽）
     * @param[zh-cn] height 高（0 表示使用内部 RT 高）
     * @return[zh-cn] 深度纹理句柄
     *
     * @brief[en] Creates a depth attachment texture (D24S8)
     * @param[en] renderer Renderer
     * @param[en] flags Texture flags (default RT | U/V clamp)
     * @param[en] width Width (0 uses the internal RT width)
     * @param[en] height Height (0 uses the internal RT height)
     * @return[en] Depth texture handle
     */
    protected func createDepthRT(
        renderer: ThreeRenderer,
        flags!: UInt64 = GfxTextureFlag.RT | GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP,
        width!: Int64 = 0,
        height!: Int64 = 0
    ): GfxTextureHandle {
        let w = if (width > 0) { width } else { this._width }
        let h = if (height > 0) { height } else { this._height }
        return renderer.backend.createTexture2D(UInt16(w), UInt16(h), false, 1u16, GfxTextureFormat.D24S8, flags, None)
    }

    /**
     * @brief[zh-cn] 由单个颜色纹理创建 frame buffer
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] colorTex 颜色纹理
     * @return[zh-cn] frame buffer 句柄
     *
     * @brief[en] Creates a frame buffer from a single color texture
     * @param[en] renderer Renderer
     * @param[en] colorTex Color texture
     * @return[en] Frame buffer handle
     */
    protected func createFrameBuffer(renderer: ThreeRenderer, colorTex: GfxTextureHandle): GfxFrameBufferHandle {
        let handles = Array<GfxTextureHandle>(1, { _ => colorTex })
        return renderer.backend.createFrameBufferFromHandles(handles, true)
    }

    /**
     * @brief[zh-cn] 由颜色 + 深度纹理创建 frame buffer
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] colorTex 颜色纹理
     * @param[zh-cn] depthTex 深度纹理
     * @return[zh-cn] frame buffer 句柄
     * @explain[zh-cn] handle 顺序固定为 [0]=color、[1]=depth。
     *
     * @brief[en] Creates a frame buffer from color and depth textures
     * @param[en] renderer Renderer
     * @param[en] colorTex Color texture
     * @param[en] depthTex Depth texture
     * @return[en] Frame buffer handle
     * @explain[en] Handle order is fixed to [0]=color, [1]=depth.
     */
    protected func createFrameBufferWithDepth(
        renderer: ThreeRenderer,
        colorTex: GfxTextureHandle,
        depthTex: GfxTextureHandle
    ): GfxFrameBufferHandle {
        let handles = Array<GfxTextureHandle>(2, { i => if (i == 0) { colorTex } else { depthTex } })
        return renderer.backend.createFrameBufferFromHandles(handles, true)
    }

    /**
     * @brief[zh-cn] 销毁纹理（无效句柄自动跳过）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] tex 纹理句柄
     *
     * @brief[en] Destroys a texture (invalid handles are skipped)
     * @param[en] renderer Renderer
     * @param[en] tex Texture handle
     */
    protected func destroyTexture(renderer: ThreeRenderer, tex: GfxTextureHandle): Unit {
        if (tex.isValid) {
            renderer.backend.destroyTexture(tex)
        }
    }

    /**
     * @brief[zh-cn] 销毁 frame buffer（无效句柄自动跳过）
     * @param[zh-cn] renderer 渲染器
     * @param[zh-cn] fb frame buffer 句柄
     *
     * @brief[en] Destroys a frame buffer (invalid handles are skipped)
     * @param[en] renderer Renderer
     * @param[en] fb Frame buffer handle
     */
    protected func destroyFrameBuffer(renderer: ThreeRenderer, fb: GfxFrameBufferHandle): Unit {
        if (fb.isValid) {
            renderer.backend.destroyFrameBuffer(fb)
        }
    }

    /**
     * @brief[zh-cn] 释放场景几何体缓存与本 pass 私有 uniform 缓存
     * @explain[zh-cn] 派生 pass 的 release() 应在销毁自有 RT 后调用本方法。
     *         uniform 句柄由本 pass 私有注册表持有，必须一并释放，否则 composer
     *         重建/切换后句柄泄漏。
     *
     * @brief[en] Releases the scene geometry cache and this pass's private uniform cache
     * @explain[en] A derived pass's release() should call this after destroying its own RTs.
     *         Uniform handles are owned by this pass's private registry and must be released too;
     *         otherwise they leak after a composer rebuild/switch.
     */
    protected func releaseSceneResources(): Unit {
        if (let Some(renderer) <- this._renderer) {
            this._geometryCache.release(renderer)
        }
        this._disposePassUniforms()
    }

    /**
     * @brief[zh-cn] 释放基础 pass 持有的 GPU 资源
     * @return[zh-cn] 固定返回 true
     * @explain[zh-cn] 派生 pass 覆写后应调用 super.release()。
     *
     * @brief[en] Releases the GPU resources held by the base pass
     * @return[en] Always true
     * @explain[en] Overriding passes should call super.release().
     */
    public open override func release(): Bool {
        this.releaseSceneResources()
        return true
    }
}
