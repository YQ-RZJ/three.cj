/**
 * @file[zh-cn] SamplerBinding  自定义着色器纹理绑定
 * @brief[zh-cn] 描述「sampler 名称 + bgfx 纹理 stage + 纹理对象」的三元绑定
 * @explain[zh-cn] `ShaderMaterial` 等自定义着色器材质通过 `Material.samplerBindings`
 *          声明需要绑定的纹理。渲染器在每次 draw 前按 `stage` 绑定纹理，
 *          着色器中以 `SAMPLER2D(name, stage)` 声明对应采样器即可采样。
 *          该绑定仅描述引用关系，不拥有纹理生命周期；纹理释放由创建方负责。
 *
 * @file[en] SamplerBinding  Custom shader texture binding
 * @brief[en] Describes a "sampler name + bgfx texture stage + texture" tuple
 * @explain[en] Custom shader materials such as `ShaderMaterial` declare textures through
 *          `Material.samplerBindings`. The renderer binds each texture at its `stage`
 *          before every draw, and the shader declares `SAMPLER2D(name, stage)` to sample it.
 *          The binding only references the texture; it does not own its lifetime.
 *
 * @package three.renderers.materials
 */
package three.renderers.materials

import three.renderers.textures.Texture
import three.utils.constants.*

/**
 * @brief[zh-cn] 自定义着色器纹理绑定
 * @explain[zh-cn] 与 `Material.samplerBindings` 配合使用；stage 需与着色器内
 *          `SAMPLER2D` 的寄存器编号一致（见 `three.renderers.shaders.SamplerStages`）。
 *
 * @brief[en] Custom shader texture binding
 * @explain[en] Used together with `Material.samplerBindings`; `stage` must match the register
 *          index of the shader-side `SAMPLER2D` declaration (see `three.renderers.shaders.SamplerStages`).
 */
public class SamplerBinding {
    /**
     * @brief[zh-cn] 着色器中声明的 sampler 名称
     *
     * @brief[en] Sampler name declared in the shader
     */
    public let name: String

    /**
     * @brief[zh-cn] bgfx 纹理 stage（与着色器 SAMPLER2D 的第二参数一致）
     *
     * @brief[en] bgfx texture stage (matches the second argument of the shader's SAMPLER2D)
     */
    public let stage: UInt8

    /**
     * @brief[zh-cn] 待绑定的纹理
     *
     * @brief[en] Texture to bind
     */
    public let texture: Texture

    /**
     * @brief[zh-cn] 水平环绕模式（`RepeatWrapping` / `ClampToEdgeWrapping` / `MirroredRepeatWrapping`）
     * @explain[zh-cn] 逐 draw 覆盖采样状态；默认 `RepeatWrapping`，与既有绑定行为一致。
     *          用于 `.efkmat` 材质纹理的 `TextureWrapType` 等逐槽位采样需求。
     *
     * @brief[en] Horizontal wrap mode (`RepeatWrapping` / `ClampToEdgeWrapping` / `MirroredRepeatWrapping`)
     * @explain[en] Overrides the sampler state per draw; defaults to `RepeatWrapping`, matching the
     *          previous binding behaviour. Used for per-slot sampling needs such as the `.efkmat`
     *          material texture `TextureWrapType`.
     */
    public let wrapS: Int64

    /**
     * @brief[zh-cn] 垂直环绕模式
     *
     * @brief[en] Vertical wrap mode
     */
    public let wrapT: Int64

    /**
     * @brief[zh-cn] 构造一条纹理绑定（默认 Repeat 环绕）
     * @param[zh-cn] name sampler 名称
     * stage 纹理 stage
     * texture 纹理对象
     *
     * @brief[en] Creates one texture binding (Repeat wrapping by default)
     * @param[en] name Sampler name
     * stage Texture stage
     * texture Texture object
     */
    public init(name: String, stage: UInt8, texture: Texture) {
        this.name = name
        this.stage = stage
        this.texture = texture
        this.wrapS = RepeatWrapping
        this.wrapT = RepeatWrapping
    }

    /**
     * @brief[zh-cn] 构造一条带环绕模式的纹理绑定
     * @param[zh-cn] name sampler 名称
     * stage 纹理 stage
     * texture 纹理对象
     * wrapS 水平环绕模式
     * wrapT 垂直环绕模式
     *
     * @brief[en] Creates a texture binding with explicit wrap modes
     * @param[en] name Sampler name
     * stage Texture stage
     * texture Texture object
     * wrapS Horizontal wrap mode
     * wrapT Vertical wrap mode
     */
    public init(name: String, stage: UInt8, texture: Texture, wrapS: Int64, wrapT: Int64) {
        this.name = name
        this.stage = stage
        this.texture = texture
        this.wrapS = wrapS
        this.wrapT = wrapT
    }
}
