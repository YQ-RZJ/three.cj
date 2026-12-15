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
 * @file[zh-cn] renderers_common_storage3dtexture 存储 3D 纹理族（Storage3DTexture /
 * ComputeTexture3DBinding）的 Lua 绑定（three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.common.Storage3DTexture / ComputeTexture3DBinding 绑定为 Lua 类型
 * @explain[zh-cn]
 * - Storage3DTexture：构造 new(width, height, depth[, format, wrap, filter])。format 取值同
 *   GfxTextureFormat.value()（默认 RGBA32F），wrap/filter 取值同 three.utils.constants 的
 *   环绕/过滤常量；纹理内容由 compute 在 GPU 侧写入，`image` 为空。属性：width/height/depth（读写）、
 *   volumeDepth（只读，等价于 depth）、gfxFormat（只读数值）、gpuHandle（只读，注册为
 *   GfxTextureHandle 对象）、releasable（只读）。方法：release()（幂等，返回本次是否真正释放）。
 * - ComputeTexture3DBinding：构造 new(slot, texture[, access])。texture 为已注册的
 *   Storage3DTexture；access 取值同 GfxAccess.value()（默认 1 = Write）。属性 slot/texture/access
 *   均可读写。配合 ThreeRenderer.compute 的 textures3D 参数使用。
 *
 * @file[en] renderers_common_storage3dtexture  Lua bindings of the storage 3D texture family
 * (Storage3DTexture / ComputeTexture3DBinding) (three.script.prebind)
 * @brief[en] Binds three.renderers.common.Storage3DTexture / ComputeTexture3DBinding as Lua types
 * @explain[en]
 * - Storage3DTexture: constructor new(width, height, depth[, format, wrap, filter]). format uses the
 *   GfxTextureFormat.value() numbering (RGBA32F by default); wrap/filter use the
 *   three.utils.constants wrap/filter constants. Contents are written by compute on the GPU and
 *   `image` stays empty. Properties: width/height/depth (read-write), volumeDepth (read-only, equal
 *   to depth), gfxFormat (read-only number), gpuHandle (read-only, registered as a GfxTextureHandle
 *   object), releasable (read-only). Methods: release() (idempotent, returns whether this call
 *   actually released).
 * - ComputeTexture3DBinding: constructor new(slot, texture[, access]). texture is a registered
 *   Storage3DTexture; access uses the GfxAccess.value() numbering (1 = Write by default).
 *   slot/texture/access are all read-write. Used with ThreeRenderer.compute's textures3D parameter.
 */
package three.script.prebind

import three.renderers.common.ComputeTexture3DBinding
import three.renderers.common.Storage3DTexture
import three.script.vm.*
import three.script.binding.*
import three.utils.constants.*

/**
 * @brief[zh-cn] 安装 Storage3DTexture 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.Storage3DTexture）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of Storage3DTexture
 * @param[en] vm The target virtual machine (class table at three.renderers.common.Storage3DTexture)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installStorage3DTexture(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.Storage3DTexture")
    // ===== 构造：new(width, height, depth[, format, wrap, filter]) =====
    b.constructor {
        args => Storage3DTexture(
            prebindInt(args, 0, default: 1),
            prebindInt(args, 1, default: 1),
            prebindInt(args, 2, default: 1),
            format: prebindGfxTextureFormat(prebindInt(args, 3, default: 85)),
            wrap: prebindInt(args, 4, default: ClampToEdgeWrapping),
            filter: prebindInt(args, 5, default: NearestFilter)
        )
    }
    // ===== 属性 =====
    b.property("width", getter: Some({ref => LuaValue.of(ref.cast<Storage3DTexture>().width)}),
        setter: Some({ref, v => ref.cast<Storage3DTexture>().width = v.intValue()}))
    b.property("height", getter: Some({ref => LuaValue.of(ref.cast<Storage3DTexture>().height)}),
        setter: Some({ref, v => ref.cast<Storage3DTexture>().height = v.intValue()}))
    b.property("depth", getter: Some({ref => LuaValue.of(ref.cast<Storage3DTexture>().depth)}),
        setter: Some({ref, v => ref.cast<Storage3DTexture>().depth = v.intValue()}))
    b.property("volumeDepth",
        getter: Some({ref => LuaValue.of(ref.cast<Storage3DTexture>().volumeDepth)}))
    b.property("gfxFormat",
        getter: Some({ref => LuaValue.of(Int64(ref.cast<Storage3DTexture>().gfxFormat.value()))}))
    b.property("gpuHandle",
        getter: Some({ref => prebindRegister(ref.cast<Storage3DTexture>().gpuHandle,
            "three.renderers.common.GfxTextureHandle")}))
    // ===== IReleasable =====
    b.property("releasable", getter: Some({ref => LuaValue.of(ref.cast<Storage3DTexture>().releasable)}))
    b.method("release") {
        ref, _ => [LuaValue.of(ref.cast<Storage3DTexture>().release())]
    }
    b.install(vm)
}

/**
 * @brief[zh-cn] 安装 ComputeTexture3DBinding 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.ComputeTexture3DBinding）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of ComputeTexture3DBinding
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.common.ComputeTexture3DBinding)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installComputeTexture3DBinding(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.ComputeTexture3DBinding")
    // ===== 构造：new(slot, texture[, access]) =====
    b.constructor {
        args => ComputeTexture3DBinding(prebindInt(args, 0, default: 0),
            prebindAs<Storage3DTexture>(args, 1), access: prebindGfxAccess(prebindInt(args, 2, default: 1)))
    }
    // ===== 属性 =====
    b.property("slot", getter: Some({ref => LuaValue.of(ref.cast<ComputeTexture3DBinding>().slot)}),
        setter: Some({ref, v => ref.cast<ComputeTexture3DBinding>().slot = v.intValue()}))
    b.property("texture",
        getter: Some({ref => prebindRegister(ref.cast<ComputeTexture3DBinding>().texture,
            "three.renderers.common.Storage3DTexture")}),
        setter: Some({ref, v => ref.cast<ComputeTexture3DBinding>().texture = prebindAsValue<Storage3DTexture>(v)}))
    b.property("access",
        getter: Some({ref => LuaValue.of(Int64(ref.cast<ComputeTexture3DBinding>().access.value()))}),
        setter: Some({ref, v => ref.cast<ComputeTexture3DBinding>().access = prebindGfxAccess(v.intValue())}))
    b.install(vm)
}
