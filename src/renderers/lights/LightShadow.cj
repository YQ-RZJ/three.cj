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
 * @file[zh-cn] 光源阴影配置基类
 * @brief[zh-cn] 光源阴影配置的抽象基类，各具体光源阴影类型继承本类
 * @explain[zh-cn]
 * 本类仅是配置/状态容器，阴影图（map/mapPass）的实际生成由渲染器内部完成。
 * 包含阴影相机、偏置、模糊半径、阴影贴图尺寸、CSM 级联配置等属性。
 * 子类包括 DirectionalLightShadow、PointLightShadow、SpotLightShadow。
 *
 * @file[en] Light Shadow Base Class
 * @brief[en] Abstract base class for light shadow configuration, subclassed by concrete shadow types
 * @explain[en]
 * This class is a configuration/state container only;
 * the actual shadow map (map/mapPass) generation is handled internally by the renderer.
 * Contains shadow camera, bias, blur radius, shadow map size, CSM cascade configuration, etc.
 * Subclasses include DirectionalLightShadow, PointLightShadow, SpotLightShadow.
 */
package three.renderers.lights

import three.utils.safe.IReleasable
import three.core.math.*
import three.renderers.buffer.*
import three.renderers.geometry.*
import three.scene.objects.*
import three.core.time.*
import three.renderers.rendertarget.*
import three.core.event.*
import three.renderers.cameras.*
import three.utils.constants.*
import three.utils.log.*
import three.utils.log.macros.*
import std.collection.*
import std.math.*
import three._vendor.fastjson.*
import three._vendor.fastjson.macros.*
import three._vendor.fastjson.stream.*

/**
 * @brief[zh-cn] 光源阴影配置的抽象基类，各具体光源阴影类型继承本类
 * @explain[zh-cn]
 * 本类仅是配置/状态容器，阴影图（map/mapPass）的实际生成由渲染器内部完成。
 * 包含阴影相机、偏置、模糊半径、阴影贴图尺寸、CSM 级联配置等属性。
 * 子类包括 DirectionalLightShadow、PointLightShadow、SpotLightShadow。
 *
 * @brief[en] Abstract base class for light shadow configuration, subclassed by concrete shadow types
 * @explain[en]
 * This class is a configuration/state container only;
 * the actual shadow map (map/mapPass) generation is handled internally by the renderer.
 * Contains shadow camera, bias, blur radius, shadow map size, CSM cascade configuration, etc.
 * Subclasses include DirectionalLightShadow, PointLightShadow, SpotLightShadow.
 */
@JsonAdapter[polymorphic = true ; ignorePrivate = true ; ignorePrivate = true]
public open class LightShadow <: IReleasable {
    /**
     * @brief[zh-cn] 光源观察世界的视角相机
     *
     * @brief[en] The camera used to view the world from the light's perspective
     */
    @JsonIgnore
    public var camera: Camera

    /**
     * @brief[zh-cn] 阴影强度，默认1，有效范围[0, 1]
     *
     * @brief[en] Shadow intensity, default 1, valid range [0, 1]
     */
    public var intensity: Float64

    /**
     * @brief[zh-cn] 阴影贴图偏置，默认0，微小调整可减少阴影瑕疵
     *
     * @brief[en] Shadow map bias, default 0, small adjustments reduce shadow artifacts
     */
    public var bias: Float64

    /**
     * @brief[zh-cn] 沿物体法线方向对采样位置的偏置量，默认0
     *
     * @brief[en] Normal bias for sample position offset along surface normal, default 0
     */
    public var normalBias: Float64

    /**
     * @brief[zh-cn] 阴影偏置节点（扩展点），默认None
     * @explain[zh-cn]
     * 对应 three.js 的 biasNode（节点式偏置）。本引擎已移除 nodes 系统，故以 Option<Any> 作为
     * 外部注入的偏置覆盖钩子：当值为 Float64 时，渲染器用它覆盖 bias；为空或类型不符时沿用 bias，
     * 保持原有行为。序列化时跳过（@JsonIgnore）。
     *
     * @brief[en] Shadow bias node (extension point), default None
     * @explain[en]
     * Corresponds to three.js biasNode. The node system is removed in this engine, so this is an
     * Option<Any> hook for external bias override: when the value is Float64 the renderer overrides
     * bias with it; when None or type-mismatched it falls back to bias (original behavior).
     * Skipped in serialization (@JsonIgnore).
     */
    @JsonIgnore
    public var biasNode: Option<Any>

    /**
     * @brief[zh-cn] 阴影边缘模糊半径，大于1时模糊边缘，过大值会导致条带瑕疵
     *
     * @brief[en] Shadow edge blur radius, values > 1 blur edges, too large causes banding artifacts
     */
    public var radius: Float64

    /**
     * @brief[zh-cn] 模糊VSM阴影贴图时的采样数量，默认8
     *
     * @brief[en] Number of samples when blurring VSM shadow maps, default 8
     */
    public var blurSamples: Int64

    /**
     * @brief[zh-cn] 阴影贴图宽高（必须是2的幂），值越大质量越好但更耗时
     *
     * @brief[en] Shadow map width and height (must be power of 2), larger values improve quality but cost more
     */
    public var mapSize: Vector2

    /**
     * @brief[zh-cn] 阴影纹理类型，默认UnsignedByteType
     *
     * @brief[en] Shadow map texture type, default UnsignedByteType
     */
    public var mapType: Int64

    /**
     * @brief[zh-cn] 由内部相机生成的深度贴图，超过某像素深度的位置视为在阴影中
     *
     * @brief[en] Depth map generated by the internal camera, positions exceeding pixel depth are in shadow
     */
    @JsonIgnore
    public var map: Option<RenderTarget>

    /**
     * @brief[zh-cn] 由内部相机生成的分布贴图，基于深度分布计算遮挡
     *
     * @brief[en] Distribution map generated by the internal camera, computes occlusion from depth distribution
     */
    @JsonIgnore
    public var mapPass: Option<RenderTarget>

    /**
     * @brief[zh-cn] 模型空间到阴影相机空间的矩阵，用于在阴影贴图中查询位置与深度
     *
     * @brief[en] Matrix from model space to shadow camera space, used to query position and depth in the shadow map
     */
    public var matrix: Matrix4

    /**
     * @brief[zh-cn] 是否自动更新光源阴影，无需动态光照/阴影时可设为false
     *
     * @brief[en] Whether to automatically update the light shadow, set to false when dynamic lighting/shadow is not needed
     */
    public var autoUpdate: Bool

    /**
     * @brief[zh-cn] 设为true时，下次render调用会更新阴影贴图
     *
     * @brief[en] When set to true, the next render call will update the shadow map
     */
    public var needsUpdate: Bool

    /**
     * @brief[zh-cn] 阴影贴图分布类型（Single/Omni/Cascade）
     *
     * @brief[en] Shadow map distribution type (Single/Omni/Cascade)
     */
    public var smType: Int64

    /**
     * @brief[zh-cn] 深度计算方式（InvZ/Linear）
     *
     * @brief[en] Depth calculation method (InvZ/Linear)
     */
    public var depthImpl: Int64

    /**
     * @brief[zh-cn] 深度打包方式（RGBA/VSM）
     *
     * @brief[en] Depth packing method (RGBA/VSM)
     */
    public var packDepth: Int64

    /**
     * @brief[zh-cn] CSM级联数量，仅当smType==Cascade时有效，默认4
     *
     * @brief[en] CSM cascade count, only effective when smType==Cascade, default 4
     */
    public var cascadeCount: Int64

    /**
     * @brief[zh-cn] CSM级联切分系数（lambda），0=均匀切分，1=对数切分，默认0.5
     *
     * @brief[en] CSM cascade split lambda, 0=uniform split, 1=logarithmic split, default 0.5
     */
    public var cascadeLambda: Float64

    /**
     * @brief[zh-cn] CSM各级near/far距离数组，长度=cascadeCount+1，由updateMatrices计算
     *
     * @brief[en] CSM per-cascade near/far distance array, length=cascadeCount+1, computed by updateMatrices
     */
    public var cascadeSplits: ArrayList<Float64>

    /**
     * @brief[zh-cn] CSM各级阴影相机数组，长度=cascadeCount，每级独立OrthographicCamera
     *
     * @brief[en] CSM per-cascade shadow camera array, length=cascadeCount, each with independent OrthographicCamera
     */
    public var cascadeCameras: ArrayList<OrthographicCamera>

    /**
     * @brief[zh-cn] 阴影相机视锥体，渲染器内部用于裁剪
     *
     * @brief[en] Shadow camera frustum, used internally by the renderer for culling
     */
    @JsonIgnore
    private var _frustum: Frustum

    /**
     * @brief[zh-cn] 阴影贴图帧范围，按视口分割时使用
     *
     * @brief[en] Shadow map frame extents, used when viewport splitting
     */
    @JsonIgnore
    private var _frameExtents: Vector2

    /**
     * @brief[zh-cn] 需要渲染的视口数量
     *
     * @brief[en] Number of viewports to render
     */
    @JsonIgnore
    private var _viewportCount: Int64

    /**
     * @brief[zh-cn] 各视口定义数组
     *
     * @brief[en] Viewport definition array
     */
    @JsonIgnore
    private var _viewports: ArrayList<Vector4>

    /**
     * @brief[zh-cn] 构造一个新的光源阴影配置
     * @param[zh-cn] camera 光源观察世界的视角相机
     *
     * @brief[en] Construct a new light shadow configuration
     * @param[en] camera The camera used to view the world from the light's perspective
     */
    public init(camera: Camera) {
        this.camera = camera
        this.intensity = 1.0
        this.bias = 0.0
        this.biasNode = None
        this.normalBias = 0.0
        this.radius = 1.0
        this.blurSamples = 8
        this.mapSize = Vector2(512.0, 512.0)
        this.mapType = UnsignedByteType
        this.map = None
        this.mapPass = None
        this.matrix = Matrix4()
        this.autoUpdate = true
        this.needsUpdate = false
        this.smType = SM_TYPE_SINGLE
        this.depthImpl = DEPTH_IMPL_INVZ
        this.packDepth = PACK_DEPTH_RGBA
        this.cascadeCount = 0
        this.cascadeLambda = 0.5
        this.cascadeSplits = ArrayList<Float64>()
        this.cascadeCameras = ArrayList<OrthographicCamera>()
        this._frustum = Frustum()
        this._frameExtents = Vector2(1.0, 1.0)
        this._viewportCount = 1
        this._viewports = ArrayList<Vector4>()
        this._viewports.add(Vector4(0.0, 0.0, 1.0, 1.0))
    }

    /**
     * @brief[zh-cn] 无参构造，供fastjson反序列化使用
     *
     * @brief[en] No-argument constructor, used by fastjson deserialization
     */
    public init() {
        this.camera = Camera()
        this.intensity = 1.0
        this.bias = 0.0
        this.biasNode = None
        this.normalBias = 0.0
        this.radius = 1.0
        this.blurSamples = 8
        this.mapSize = Vector2(512.0, 512.0)
        this.mapType = UnsignedByteType
        this.map = None
        this.mapPass = None
        this.matrix = Matrix4()
        this.autoUpdate = true
        this.needsUpdate = false
        this.smType = SM_TYPE_SINGLE
        this.depthImpl = DEPTH_IMPL_INVZ
        this.packDepth = PACK_DEPTH_RGBA
        this.cascadeCount = 0
        this.cascadeLambda = 0.5
        this.cascadeSplits = ArrayList<Float64>()
        this.cascadeCameras = ArrayList<OrthographicCamera>()

        this._frustum = Frustum()
        this._frameExtents = Vector2(1.0, 1.0)
        this._viewportCount = 1
        this._viewports = ArrayList<Vector4>()
        this._viewports.add(Vector4(0.0, 0.0, 1.0, 1.0))
    }

    /**
     * @brief[zh-cn] 获取本阴影需要渲染的视口数量
     * @return[zh-cn] 视口数量
     *
     * @brief[en] Get the number of viewports to render for this shadow
     * @return[en] Number of viewports
     */
    public func getViewportCount(): Int64 {
        return this._viewportCount
    }

    /**
     * @brief[zh-cn] 获取阴影相机的视锥体，渲染器内部用于裁剪物体
     * @return[zh-cn] 视锥体
     *
     * @brief[en] Get the shadow camera frustum, used internally by the renderer for culling
     * @return[en] The frustum
     */
    public func getFrustum(): Frustum {
        return this._frustum
    }

    /**
     * @brief[zh-cn] 更新相机与阴影矩阵，渲染器内部调用
     * @param[zh-cn] light 正在渲染阴影的光源
     *
     * @brief[en] Update the camera and shadow matrix, called internally by the renderer
     * @param[en] light The light for which the shadow is being rendered
     */
    public open func updateMatrices(light: Light): Unit {
        let shadowCamera = this.camera
        let shadowMatrix = this.matrix

        // 光源在世界空间中的位置 = light.matrixWorld 的平移分量
        var lightPos = Vector3()
        @LogDebug(["LightShadow", "BEFORE setFromMatrixPosition lightPos"])
        lightPos.setFromMatrixPosition(light.matrixWorld)
        @LogDebug(["LightShadow", "AFTER setFromMatrixPosition lightPos=(${lightPos.x},${lightPos.y},${lightPos.z})"])
        shadowCamera.position.copy(lightPos)

        // 构造观察目标：使用 light.target.matrixWorld 的位置
        // 方向光和聚光都含有 target 属性
        var lookTarget = Vector3()
        @LogDebug(["LightShadow", "BEFORE match light.target"])
        match (light) {
            case dl: DirectionalLight => lookTarget.setFromMatrixPosition(dl.target.matrixWorld)
            case sl: SpotLight => lookTarget.setFromMatrixPosition(sl.target.matrixWorld)
            // 兜底（理论上不执行）：回退到光源前方 -Z 方向
            case _ => lookTarget.setFromMatrixPosition(light.matrixWorld)
        }
        @LogDebug(["LightShadow", "AFTER match target=(${lookTarget.x},${lookTarget.y},${lookTarget.z})"])
        @LogDebug(["LightShadow", "BEFORE lookAt"])
        shadowCamera.lookAt(lookTarget)
        @LogDebug(["LightShadow", "AFTER lookAt"])
        @LogDebug(["LightShadow", "BEFORE updateMatrixWorld"])
        shadowCamera.updateMatrixWorld(false)
        @LogDebug(["LightShadow", "AFTER updateMatrixWorld"])

        var projScreenMatrix = Matrix4().multiplyMatrices(shadowCamera.projectionMatrix, shadowCamera.matrixWorldInverse)
        // Ignore: 仓颉版 Frustum 暂未支持 coordinateSystem/reversedDepth 参数，保留单参数形式（当前 bgfx 后端下等价）。
        @LogDebug(["LightShadow", "BEFORE frustum setFromProjectionMatrix"])
        this._frustum.setFromProjectionMatrix(projScreenMatrix)
        @LogDebug(["LightShadow", "AFTER frustum setFromProjectionMatrix"])

        // WebGPU 坐标系或反向深度时使用 Identity Z 分支，
        // 否则使用标准 [0,1] Z 映射。
        if (shadowCamera.coordinateSystem == WebGPUCoordinateSystem || shadowCamera.reversedDepth) {
            shadowMatrix.set(0.5, 0.0, 0.0, 0.5, 0.0, 0.5, 0.0, 0.5, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 0.0, 1.0)
        } else {
            shadowMatrix.set(0.5, 0.0, 0.0, 0.5, 0.0, 0.5, 0.0, 0.5, 0.0, 0.0, 0.5, 0.5, 0.0, 0.0, 0.0, 1.0)
        }
        @LogDebug(["LightShadow", "AFTER shadowMatrix.set"])
        shadowMatrix.multiply(projScreenMatrix)
        @LogDebug(["LightShadow", "AFTER shadowMatrix.multiply"])
    }

    /**
     * @brief[zh-cn] 计算级联阴影贴图（CSM）的切分距离
     * @param[zh-cn] numSplits 级联数量（默认CSM_CASCADE_COUNT=4）
     * nearClip 主相机近裁剪面
     * farClip 主相机远裁剪面
     * splitLambda 切分系数（0=均匀，1=对数，默认0.5）
     * @return[zh-cn] 切分距离数组（长度=numSplits+1，索引0=nearClip，索引numSplits=farClip）
     *
     * @brief[en] Calculate cascade shadow map (CSM) split distances
     * @param[en] numSplits Number of cascades (default CSM_CASCADE_COUNT=4)
     * nearClip Main camera near clipping plane
     * farClip Main camera far clipping plane
     * splitLambda Split lambda (0=uniform, 1=logarithmic, default 0.5)
     * @return[en] Split distance array (length=numSplits+1, index 0=nearClip, index numSplits=farClip)
     */
    public func calculateCascadeSplits(numSplits: Int64, nearClip: Float64, farClip: Float64, splitLambda: Float64): ArrayList<Float64> {
        let splits = ArrayList<Float64>()
        // 索引 0 = nearClip
        splits.add(nearClip)
        for (i in 1..numSplits) {
            let p = Float64(i) / Float64(numSplits)
            // 对数切分
            let logSplit = nearClip * pow(farClip / nearClip, p)
            // 均匀切分
            let uniSplit = nearClip + (farClip - nearClip) * p
            // 混合
            let split = uniSplit + splitLambda * (logSplit - uniSplit)
            splits.add(split)
        }
        // 索引 numSplits = farClip
        splits.add(farClip)
        return splits
    }

    /**
     * @brief[zh-cn] 初始化CSM级联阴影相机数组，仅当smType==Cascade时调用
     * @explain[zh-cn]
     * 每级创建一个独立的OrthographicCamera，共用同一near/far但left/right/top/bottom不同。
     * 对照 16-shadowmaps: DirectionalLightShadow 使用 4 级 OrthographicCamera，每级 atlas quadrant 对应一个 camera。
     *
     * @brief[en] Initialize CSM cascade shadow camera array, only called when smType==Cascade
     * @explain[en]
     * Each cascade creates an independent OrthographicCamera sharing the same near/far but with different left/right/top/bottom.
     * Cf. 16-shadowmaps: DirectionalLightShadow uses 4 OrthographicCameras, one per atlas quadrant.
     */
    public func initCascadeCameras(): Unit {
        if (this.cascadeCameras.size >= Int64(this.cascadeCount)) {
            return
        }
        // 创建缺失的级联相机（默认与主 camera 相同的 near/far）
        for (i in this.cascadeCameras.size..Int64(this.cascadeCount)) {
            let cam = OrthographicCamera(left: -5.0, right: 5.0, top: 5.0, bottom: -5.0, near: 0.5, far: 500.0)
            this.cascadeCameras.add(cam)
        }
    }

    /**
     * @brief[zh-cn] 更新CSM级联阴影相机参数
     * @param[zh-cn] light 正在渲染阴影的DirectionalLight
     * mainCamera 主相机，提供near/far用于切分
     * cascadeIndex 当前级联索引（0..cascadeCount-1）
     *
     * @brief[en] Update CSM cascade shadow camera parameters
     * @param[en] light The DirectionalLight for which the shadow is being rendered
     * mainCamera The main camera providing near/far for splitting
     * cascadeIndex Current cascade index (0..cascadeCount-1)
     */
    public open func updateCascadeMatrices(light: Light, mainCamera: Camera, cascadeIndex: Int64): Unit {
        if (cascadeIndex < 0 || cascadeIndex >= Int64(this.cascadeCount)) {
            return
        }
        if (cascadeIndex >= this.cascadeCameras.size) {
            return
        }
        let cascadeCam = this.cascadeCameras[cascadeIndex]
        // 计算各级 near/far（基于主相机 near/far 与 cascadeSplits）
        let nearSplit = this.cascadeSplits[cascadeIndex]
        let farSplit = this.cascadeSplits[cascadeIndex + 1]
        cascadeCam.near = nearSplit
        cascadeCam.far = farSplit
        cascadeCam.updateProjectionMatrix()
    }

    /**
     * @brief[zh-cn] 返回指定索引的视口定义
     * @param[zh-cn] viewportIndex 视口索引
     * @return[zh-cn] 视口定义向量
     *
     * @brief[en] Return the viewport definition at the specified index
     * @param[en] viewportIndex Viewport index
     * @return[en] Viewport definition vector
     */
    public func getViewport(viewportIndex: Int64): Vector4 {
        return this._viewports[viewportIndex]
    }

    /**
     * @brief[zh-cn] 返回帧范围
     * @return[zh-cn] 帧范围向量
     *
     * @brief[en] Return the frame extents
     * @return[en] Frame extents vector
     */
    public func getFrameExtents(): Vector2 {
        return this._frameExtents
    }

    /**
     * @brief[zh-cn] 释放本实例分配的GPU相关资源
     *
     * @brief[en] Release GPU-related resources allocated by this instance
     */
    public func release(): Bool {
        // 仓颉：map/mapPass 已具体化为 Option<RenderTarget>，直接调用 release()。
        if (let Some(rt) <- this.map) {
            rt.release()
        }
        this.map = None
        if (let Some(rt) <- this.mapPass) {
            rt.release()
        }
        this.mapPass = None
        return true
    }

    /**
     * @brief[zh-cn] 将给定光源阴影实例的值复制到本实例
     * @param[zh-cn] source 源光源阴影实例
     * @return[zh-cn] 本实例
     *
     * @brief[en] Copy the values from the given light shadow instance to this instance
     * @param[en] source The source light shadow instance
     * @return[en] This instance
     */
    public open func copy(source: LightShadow): LightShadow {
        // source.camera.clone() 返回 Object3D，需运行时转型回 Camera。
        let clonedCam = source.camera.clone()
        match (clonedCam) {
            case c: Camera => this.camera = c
            case _ => ()
        }
        this.intensity = source.intensity
        this.bias = source.bias
        this.radius = source.radius
        this.autoUpdate = source.autoUpdate
        this.needsUpdate = source.needsUpdate
        this.normalBias = source.normalBias
        this.blurSamples = source.blurSamples
        this.mapSize.copy(source.mapSize)
        this.biasNode = source.biasNode
        return this
    }

    /**
     * @brief[zh-cn] 计算实际生效的阴影偏置
     * @explain[zh-cn] 当 biasNode 为 Float64 时以其覆盖 bias，否则返回 bias（保持原有行为）。
     * @return[zh-cn] 实际生效的阴影偏置
     *
     * @brief[en] Compute the effective shadow bias
     * @explain[en] When biasNode holds a Float64 it overrides bias; otherwise returns bias (original behavior).
     * @return[en] The effective shadow bias
     */
    public func getEffectiveBias(): Float64 {
        if (let Some(node) <- this.biasNode) {
            match (node) {
                case v: Float64 => return v
                case _ => ()
            }
        }
        return this.bias
    }

    /**
     * @brief[zh-cn] 返回一个与本实例值相同的新光源阴影实例
     * @return[zh-cn] 克隆的光源阴影实例
     *
     * @brief[en] Return a new light shadow instance with the same values as this instance
     * @return[en] Cloned light shadow instance
     */
    public func clone(): LightShadow {
        let s = LightShadow(this.camera)
        return s.copy(this)
    }

    // 将本光源阴影序列化为 JSON（手写 toJSON 兼容层已移除，改用 fastjson 宏）。
}
