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
 * @file[zh-cn] VolumeCloudPass 体积云后处理 pass
 * @brief[zh-cn] 体积云后处理 pass —— 全屏 ray marching 体积云
 * @explain[zh-cn] 改造为全屏后处理：
 *         每个像素由逆视图投影矩阵重建世界射线，与云盒 AABB 求交后逐层步进；
 *         采样 CPU 生成的 3D Simplex 噪声纹理；
 *         wang_hash 抖动、smoothstep 密度、中心差分着色、alpha 累积；
 *         最终与场景色（tDiffuse=readBuffer）over 合成输出。
 *         渲染差异：
 *         - 3D 噪声纹理（R8）用 renderer.createTexture3D（Clamp + 线性过滤，对照 LUTPass 3D 纹理范式）。
 *         - 全屏 pass 在 FS 内由 u_invViewProj + u_cameraPos 重建射线（无物体级 VS）。
 *         - 噪声用 SimplexNoise（同为 [-1,1] 3D 噪声，替代等价）。
 *         - 云盒为世界空间 AABB（u_boxCenter/u_boxHalfSize），噪声采样坐标映射到 [0,1]³。
 *         - frame 每帧自增驱动抖动动画。
 *         用法：
 *         let cloudPass = VolumeCloudPass(camera: camera)
 *         cloudPass.cloudCenter = Vector3(0.0, 0.0, 0.0)   // 云盒中心（世界）
 *         cloudPass.cloudHalfSize = Vector3(4.0, 2.0, 4.0) // 云盒半尺寸（世界）
 *         composer.addPass(RenderPass(scene, camera))
 *         composer.addPass(cloudPass)
 *
 * @file[en] VolumeCloudPass volume cloud render pass
 * @brief[en] Volume cloud post-processing pass - full-screen ray marched volume clouds
 * @explain[en] Reworked into a full-screen post-processing pass:
 *         Each pixel rebuilds a world ray from the inverse view-projection matrix, intersects
 *         the cloud box AABB and marches layer by layer.
 *         Samples a CPU-generated 3D Simplex noise texture;
 *         wang_hash jitter, smoothstep density, central-difference shading, alpha accumulation;
 *         finally over-composed with the scene color (tDiffuse=readBuffer).
 *         renderers differences:
 *         - The 3D noise texture (R8) is uploaded via renderer.createTexture3D (Clamp + linear
 *           filtering, following the LUTPass 3D texture pattern).
 *         - Rays are rebuilt in the fragment shader from u_invViewProj + u_cameraPos (no per-object VS).
 *         - Noise uses SimplexNoise (also a [-1,1] 3D noise, equivalent replacement).
 *         - The cloud box is a world-space AABB (u_boxCenter/u_boxHalfSize), noise sample coords mapped to [0,1]³.
 *         - frame increments each frame to drive the jitter animation.
 *         Usage:
 *         let cloudPass = VolumeCloudPass(camera: camera)
 *         cloudPass.cloudCenter = Vector3(0.0, 0.0, 0.0)   // cloud box center (world)
 *         cloudPass.cloudHalfSize = Vector3(4.0, 2.0, 4.0) // cloud box half size (world)
 *         composer.addPass(RenderPass(scene, camera))
 *         composer.addPass(cloudPass)
 *
 * @package volumecloud
 */
package volumecloud

import three.renderers.common.*
import three.renderers.postprocessing.ShaderPass
import three.renderers.postprocessing.EffectComposer
import three.renderers.preprocessing.PassUtils
import three.renderers.IUniformRegistry
import three.utils.memory.PtrArray
import three.utils.safe.IReleasable
import three.renderers.ThreeRenderer
import three.renderers.cameras.Camera
import three.core.math.*
import three.core.dsa.SimplexNoise
import three.utils.log.*
import three.utils.log.macros.*
import std.math.*
import three.profiler.*
import three.profiler.macros.*

/**
 * @brief[zh-cn] 体积云后处理 pass（全屏 ray marching）
 * @explain[zh-cn] 材质参数：threshold/opacity/range/steps/frame/base。
 *
 * @brief[en] Volume cloud post-processing pass (full-screen ray marching)
 * @explain[en] Material parameters: threshold/opacity/range/steps/frame/base.
 */
public class VolumeCloudPass <: ShaderPass & IReleasable {
    /**
     * 相机（每帧取 projectionMatrix × matrixWorldInverse 的逆重建射线）。
     */
    public var camera: Camera

    /**
     * 云盒中心（世界坐标）。
     */
    public var cloudCenter: Vector3

    /**
     * 云盒半尺寸（世界坐标，决定噪声纹理覆盖的世界范围）。
     */
    public var cloudHalfSize: Vector3

    /**
     * 云基准色（accumulate 起始色，默认 0x798aa0）。
     */
    public var base: Color

    /**
     * 密度阈值（默认 0.25）。
     */
    public var threshold: Float64

    /**
     * smoothstep 过渡宽度（默认 0.1）。
     */
    public var range: Float64

    /**
     * 云不透明度（默认 0.25）。
     */
    public var opacity: Float64

    /**
     * ray marching 步数（默认 100）。
     */
    public var steps: Float64

    /**
     * 帧号（每帧自增，驱动抖动种子动画）。
     */
    public var frame: Int64

    /**
     * 3D 噪声纹理边长（默认 64 平衡内存/质量）。
     */
    public var texSize: Int64

    /**
     * 3D 噪声纹理句柄（R8，texSize³，懒创建一次）。
     */
    private var _noiseTex: GfxTextureHandle = GfxTextureHandle.INVALID

    /**
     * 3D 噪声纹理是否已创建。
     */
    private var _noiseTexCreated: Bool = false

    /**
     * 挂载的渲染器（onAttach 时从 composer 持有，dispose 销毁自建纹理用）。
     */
    private var _renderer: Option<ThreeRenderer> = None

    /**
     * 矩阵上传暂存数组（替代每帧新建 Array<Float64>(16)）。
     */
    private var _invScratch: Array<Float64> = Array<Float64>(16, { _ => 0.0 })

    /**
     * 本帧 readBuffer 深度附件纹理句柄（场景深度，供体积云遮挡裁剪）。
     */
    private var _sceneDepthTex: GfxTextureHandle = GfxTextureHandle.INVALID

    /**
     * 构造 VolumeCloudPass。
     *
     * @param camera 相机（重建射线必需）
     * @param cloudCenter 云盒中心（默认原点）
     * @param cloudHalfSize 云盒半尺寸（默认 (4,2,4)）
     * @param base 云基准色（默认 0x798aa0）
     * @param threshold 密度阈值（默认 0.25）
     * @param range smoothstep 宽度（默认 0.1）
     * @param opacity 不透明度（默认 0.25）
     * @param steps 步数（默认 100）
     * @param texSize 3D 噪声边长（默认 64）
     */
    public init(
        camera: Camera,
        cloudCenter!: Vector3 = Vector3(0.0, 0.0, 0.0),
        cloudHalfSize!: Vector3 = Vector3(4.0, 2.0, 4.0),
        base!: Color = Color(0x798aa0),
        threshold!: Float64 = 0.25,
        range!: Float64 = 0.1,
        opacity!: Float64 = 0.25,
        steps!: Float64 = 100.0,
        texSize!: Int64 = 64
    ) {
        super("volumecloud", textureID: "tDiffuse")
        this.camera = camera
        this.cloudCenter = cloudCenter
        this.cloudHalfSize = cloudHalfSize
        this.base = base
        this.threshold = threshold
        this.range = range
        this.opacity = opacity
        this.steps = steps
        this.frame = 0
        this.texSize = texSize
        // 透明材质语义：needsSwap=true（基类默认）
        @LogTrace(["volumecloud", "VolumeCloudPass constructed: texSize=" + texSize.toString() +
                      " boxCenter=(${cloudCenter.x},${cloudCenter.y},${cloudCenter.z})" +
                      " boxHalf=(${cloudHalfSize.x},${cloudHalfSize.y},${cloudHalfSize.z})" +
                      " steps=" + steps.toString()])
        // 终结器兜底：GC 回收时自动执行 dispose()（函数值捕获 this，非 open 类构造器允许）
        this._finalizerFallback = Some({ => let _ = this.release() })
    }

    /**
     * 挂载到 composer 时持有渲染器引用（dispose 销毁自建 3D 纹理需要 renderer）。
     *
     * @param composer 挂载的 EffectComposer（composer.renderer 即渲染器）
     */
    public override func onAttach(composer: EffectComposer): Unit {
        super.onAttach(composer)
        this._renderer = Some(composer.renderer)
    }

    /**
     * 子类扩展钩子：submit 前绑定体积云相关 uniform。
     * 材质 uniforms 直接改值（cameraPos/threshold/opacity/range/steps/frame）；
     * bgfx 需在 submit 前经 uniforms 注册表 createUniform + setUniform 绑定。
     *
     * 绑定：
     *   - stage 1：u_cloudMap（SAMPLER3D，3D 噪声纹理）
     *   - u_cloudInvViewProj（mat4，每帧由 camera.projectionMatrix × matrixWorldInverse 求逆）
     *   - u_cameraPos / u_boxCenter / u_boxHalfSize / u_base（vec4）
     *   - u_threshold / u_range / u_opacity / u_steps / u_frame / u_texSize（vec4.x）
     *
     * 注：逆视图投影矩阵 uniform 名避开 bgfx_shader.sh 内置的 u_invViewProj
     *（BgfxShaderSource.cj 已声明，HLSL 下重名会报 X3003 redefinition）。
     *
     * @param renderer 渲染器
     * @param uniforms 已创建 tDiffuse sampler 的 uniform 注册表（继续创建体积云 uniforms）
     */
    public override func bindExtraUniforms(renderer: Renderer, uniforms: IUniformRegistry): Unit {
        // 懒创建 3D 噪声纹理（首次 submit 前生成并上传）
        if (!this._noiseTexCreated) {
            this._createNoiseTexture(renderer)
        }
        // 3D 噪声纹理绑定（stage 1，SAMPLER3D(u_cloudMap, 1)）
        let uCloudMap = this._cachedUniform("u_cloudMap", GfxUniformType.Sampler)
        this.bindTexture(
            renderer, 1u8, uCloudMap, this._noiseTex,
            GfxSamplerFlag.U_CLAMP | GfxSamplerFlag.V_CLAMP | GfxSamplerFlag.W_CLAMP
        )
        // 场景深度纹理（readBuffer 深度附件，stage 2，SAMPLER2D(tDepth, 2)）：
        // 体积云据此裁剪云层远端点，让底座/几何体遮挡云
        let uDepth = this._cachedUniform("tDepth", GfxUniformType.Sampler)
        if (this._sceneDepthTex.isValid) {
            this.bindTexture(renderer, 2u8, uDepth, this._sceneDepthTex, 0u32)
        }

        // 逆视图投影矩阵（重建世界射线：world = invViewProj × ndc）
        let uInvViewProj = this._cachedUniform("u_cloudInvViewProj", GfxUniformType.Mat4)
        let viewProj = Matrix4()
        viewProj.multiplyMatrices(this.camera.projectionMatrix, this.camera.matrixWorldInverse)
        viewProj.invert()
        viewProj.toArray(this._invScratch)
        let invMem = this._uploadMem(0, 64u32)
        PassUtils.writeFloats(invMem, this._invScratch, 16)
        this.setUniform(renderer, uInvViewProj, invMem)

        // 相机世界位置
        let camPos = this.camera.matrixWorld.getPosition()
        let uCamPos = this._cachedUniform("u_cameraPos", GfxUniformType.Vec4)
        this._setVec4Uniform(renderer, uCamPos, 1, camPos.x, camPos.y, camPos.z, 1.0)

        // 云盒中心/半尺寸
        let uBoxCenter = this._cachedUniform("u_boxCenter", GfxUniformType.Vec4)
        this._setVec4Uniform(renderer, uBoxCenter, 2, this.cloudCenter.x, this.cloudCenter.y, this.cloudCenter.z, 1.0)
        let uBoxHalfSize = this._cachedUniform("u_boxHalfSize", GfxUniformType.Vec4)
        this._setVec4Uniform(renderer, uBoxHalfSize, 3, this.cloudHalfSize.x, this.cloudHalfSize.y, this.cloudHalfSize.z, 1.0)

        // 云基准色
        let uBase = this._cachedUniform("u_base", GfxUniformType.Vec4)
        this._setVec4Uniform(renderer, uBase, 4, this.base.r, this.base.g, this.base.b, 1.0)

        // 参数（threshold/range/opacity/steps/frame）
        this._setScalarUniform(renderer, this._cachedUniform("u_threshold", GfxUniformType.Vec4), 5, this.threshold)
        this._setScalarUniform(renderer, this._cachedUniform("u_range", GfxUniformType.Vec4), 6, this.range)
        this._setScalarUniform(renderer, this._cachedUniform("u_opacity", GfxUniformType.Vec4), 7, this.opacity)
        this._setScalarUniform(renderer, this._cachedUniform("u_steps", GfxUniformType.Vec4), 8, this.steps)
        this._setScalarUniform(renderer, this._cachedUniform("u_frame", GfxUniformType.Vec4), 9, Float64(this.frame))
        this._setScalarUniform(renderer, this._cachedUniform("u_texSize", GfxUniformType.Vec4), 10, Float64(this.texSize))
        @LogTrace(["volumecloud", "bindExtraUniforms: frame=" + this.frame.toString() +
                      " texIdx=" + this._noiseTex.idx.toString() +
                      " steps=" + this.steps.toString()])
    }

    /**
     * 执行体积云 pass：帧号自增后委托基类（绑定 tDiffuse + submit quad）。
     */
    @Zone[volumecloud.VolumeCloudPass.render, name=volumeCloudPass]
    public override func render(
        renderer: ThreeRenderer,
        writeBuffer: GfxFrameBufferHandle,
        readBuffer: GfxFrameBufferHandle,
        deltaTime: Float64
    ): Unit {
        this.frame += 1
        // 取 readBuffer 深度附件（attachment 1），bindExtraUniforms 绑到 tDepth 做遮挡裁剪
        this._sceneDepthTex = this.getTexture(renderer, readBuffer, 1u8)
        super.render(renderer, writeBuffer, readBuffer, deltaTime)
    }

    /**
     * 释放体积云 pass 占用的 GPU 资源。
     * volumecloud shader program 由 PostProcessingShaders 全局管理，不在此 dispose。
     * 3D 噪声纹理为本 pass 自建，须显式销毁；全屏 quad 由 EffectComposer 统一管理。
     */
    public override func release(): Bool {
        if (this._noiseTex.isValid) {
            if (let Some(r) <- this._renderer) {
                r.gfxBackend().destroyTexture(this._noiseTex)
            }
            this._noiseTex = GfxTextureHandle.INVALID
            this._noiseTexCreated = false
        }
        // 释放本 pass 私有 uniform 句柄缓存（ShaderPass 已有清理，此处兜底）
        this._disposePassUniforms()
        return true
    }

    // ========================================================================
    // ===== 内部辅助 =====
    // ========================================================================

    /**
     * 生成 3D Simplex 噪声纹理（R8，texSize³）。
     * 生成规则：
     *   d = 1.0 - length((x,y,z) - size/2) / size
     *   data[i] = (128 + 128 * noise(x*scale/1.5, y*scale, z*scale/1.5)) * d * d
     * scale=0.05；仓颉侧用 SimplexNoise（[-1,1]，替代等价）。
     *
     * @param renderer 渲染器（createTexture3D 上传）
     */
    private func _createNoiseTexture(renderer: Renderer): Unit {
        let size = this.texSize
        let noise = SimplexNoise()
        let scale = 0.05
        let half = Float64(size) / 2.0
        let data = Array<UInt8>(size * size * size, { _ => 0u8 })
        var i = 0
        for (z in 0..size) {
            for (y in 0..size) {
                for (x in 0..size) {
                    // 距中心的归一化距离
                    let dx = Float64(x) - half
                    let dy = Float64(y) - half
                    let dz = Float64(z) - half
                    let d = 1.0 - sqrt(dx * dx + dy * dy + dz * dz) / Float64(size)
                    // 3D 噪声
                    let n = noise.noise3d(
                        Float64(x) * scale / 1.5,
                        Float64(y) * scale,
                        Float64(z) * scale / 1.5
                    )
                    let v = (128.0 + 128.0 * n) * d * d
                    data[i] = UInt8(clamp(v, 0.0, 255.0))
                    i += 1
                }
            }
        }
        let total = UInt32(size * size * size)
        let mem = PtrArray<UInt8>(Int64(total))
        PassUtils.writeUInt8Bytes(mem, data, Int64(data.size))
        // R8 3D 纹理（Clamp + 线性过滤，对照 LUTPass 3D 纹理上传范式）
        this._noiseTex = renderer.gfxBackend().createTexture3D(
            UInt16(size), UInt16(size), UInt16(size), false,
            GfxTextureFormat.R8,
            GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP | GfxTextureFlag.SAMPLER_W_CLAMP,
            Some(mem))
        this._noiseTexCreated = true
        @LogTrace(["volumecloud", "createNoiseTexture: size=" + size.toString() +
                      " texIdx=" + this._noiseTex.idx.toString()])
    }
}
