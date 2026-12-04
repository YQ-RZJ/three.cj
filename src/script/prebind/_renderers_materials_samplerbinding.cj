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
 * @file[zh-cn] renderers_materials_samplerbinding 自定义着色器纹理绑定 SamplerBinding 的 Lua 绑定
 * （three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.materials.SamplerBinding 绑定为 Lua 类型
 * @explain[zh-cn] 构造 new(name, stage, texture)：name 为着色器内 SAMPLER2D 声明的 sampler 名，
 * stage 为 bgfx 纹理 stage（可用 SamplerStages.STAGE_CUSTOM_MATERIAL_BASE() 作为起始值），
 * texture 为已注册的 three.renderers.textures.Texture 对象。
 * 绑定只读属性 name / stage / texture；通过 Material.samplerBindings 数组挂到自定义着色器材质上，
 * 渲染器在每次 draw 前按 stage 绑定。
 * 使用前提：构造与属性读取为纯数据操作，可安全调用；纹理的生命周期由创建方负责。
 *
 * @file[en] renderers_materials_samplerbinding  Lua binding of SamplerBinding
 * (three.script.prebind)
 * @brief[en] Binds three.renderers.materials.SamplerBinding as a Lua type
 * @explain[en] Constructor new(name, stage, texture): name is the sampler name declared by the
 * shader's SAMPLER2D, stage is the bgfx texture stage (SamplerStages.STAGE_CUSTOM_MATERIAL_BASE()
 * can be used as the starting value) and texture is a registered
 * three.renderers.textures.Texture object.
 * Binds the read-only name / stage / texture properties. Attach bindings to a custom shader
 * material through Material.samplerBindings; the renderer binds each texture at its stage before
 * every draw.
 * Precondition: construction and property reads are pure data operations and safe to call; the
 * texture lifetime is owned by its creator.
 */
package three.script.prebind

import three.renderers.materials.*
import three.renderers.textures.Texture
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 安装 SamplerBinding 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.materials.SamplerBinding）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of SamplerBinding
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.materials.SamplerBinding)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installSamplerBinding(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.materials.SamplerBinding")
    // ===== 构造 =====
    b.constructor {
        args => SamplerBinding(prebindStr(args, 0), UInt8(prebindInt(args, 1) & 0xFF),
            prebindAs<Texture>(args, 2))
    }
    // ===== 只读属性 =====
    b.property("name", getter: Some({ref => LuaValue.of(ref.cast<SamplerBinding>().name)}))
    b.property("stage", getter: Some({ref => LuaValue.of(Int64(ref.cast<SamplerBinding>().stage))}))
    b.property("texture", getter: Some({
        ref => prebindRegister(ref.cast<SamplerBinding>().texture, "three.renderers.textures.Texture")
    }))
    b.install(vm)
}
