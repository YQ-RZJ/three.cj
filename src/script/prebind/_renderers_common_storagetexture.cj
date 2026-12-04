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
 * @file[zh-cn] renderers_common_storagetexture 存储纹理族（StorageTexture /
 * ComputeTextureBinding）的 Lua 绑定（three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.common.StorageTexture / ComputeTextureBinding 绑定为 Lua 类型
 * @explain[zh-cn]
 * - StorageTexture：构造 new(width, height[, format, wrap, filter])。format 取值同
 *   GfxTextureFormat.value()（默认 RGBA32F），wrap/filter 取值同 three.utils.constants 的
 *   环绕/过滤常量；纹理内容由 compute 在 GPU 侧写入，`image` 为空。属性：width/height（读写）、
 *   gfxFormat（只读数值）、gpuHandle（只读，注册为 GfxTextureHandle 对象）、releasable（只读）。
 *   方法：release()（幂等，返回本次是否真正释放）。
 * - ComputeTextureBinding：构造 new(slot, texture[, access])。texture 为已注册的
 *   StorageTexture；access 取值同 GfxAccess.value()（默认 1 = Write）。属性 slot/texture/access
 *   均可读写。配合 Renderer.compute 的 textures 参数使用。
 *
 * @file[en] renderers_common_storagetexture  Lua bindings of the storage texture family
 * (StorageTexture / ComputeTextureBinding) (three.script.prebind)
 * @brief[en] Binds three.renderers.common.StorageTexture / ComputeTextureBinding as Lua types
 * @explain[en]
 * - StorageTexture: constructor new(width, height[, format, wrap, filter]). format uses the
 *   GfxTextureFormat.value() numbering (RGBA32F by default); wrap/filter use the
 *   three.utils.constants wrap/filter constants. Contents are written by compute on the GPU and
 *   `image` stays empty. Properties: width/height (read-write), gfxFormat (read-only number),
 *   gpuHandle (read-only, registered as a GfxTextureHandle object), releasable (read-only).
 *   Methods: release() (idempotent, returns whether this call actually released).
 * - ComputeTextureBinding: constructor new(slot, texture[, access]). texture is a registered
 *   StorageTexture; access uses the GfxAccess.value() numbering (1 = Write by default).
 *   slot/texture/access are all read-write. Used with Renderer.compute's textures parameter.
 */
package three.script.prebind

import three.renderers.common.ComputeTextureBinding
import three.renderers.common.StorageTexture
import three.script.vm.*
import three.script.binding.*
import three.utils.constants.*

/**
 * @brief[zh-cn] 安装 StorageTexture 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.StorageTexture）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of StorageTexture
 * @param[en] vm The target virtual machine (class table at three.renderers.common.StorageTexture)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installStorageTexture(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.StorageTexture")
    // ===== 构造：new(width, height[, format, wrap, filter]) =====
    b.constructor {
        args => StorageTexture(
            prebindInt(args, 0, default: 1),
            prebindInt(args, 1, default: 1),
            format: prebindGfxTextureFormat(prebindInt(args, 2, default: 85)),
            wrap: prebindInt(args, 3, default: ClampToEdgeWrapping),
            filter: prebindInt(args, 4, default: NearestFilter)
        )
    }
    // ===== 属性 =====
    b.property("width", getter: Some({ref => LuaValue.of(ref.cast<StorageTexture>().width)}),
        setter: Some({ref, v => ref.cast<StorageTexture>().width = v.intValue()}))
    b.property("height", getter: Some({ref => LuaValue.of(ref.cast<StorageTexture>().height)}),
        setter: Some({ref, v => ref.cast<StorageTexture>().height = v.intValue()}))
    b.property("gfxFormat",
        getter: Some({ref => LuaValue.of(Int64(ref.cast<StorageTexture>().gfxFormat.value()))}))
    b.property("gpuHandle",
        getter: Some({ref => prebindRegister(ref.cast<StorageTexture>().gpuHandle,
            "three.renderers.common.GfxTextureHandle")}))
    // ===== IReleasable =====
    b.property("releasable", getter: Some({ref => LuaValue.of(ref.cast<StorageTexture>().releasable)}))
    b.method("release") {
        ref, _ => [LuaValue.of(ref.cast<StorageTexture>().release())]
    }
    b.install(vm)
}

/**
 * @brief[zh-cn] 安装 ComputeTextureBinding 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.ComputeTextureBinding）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of ComputeTextureBinding
 * @param[en] vm The target virtual machine (class table at three.renderers.common.ComputeTextureBinding)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installComputeTextureBinding(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.ComputeTextureBinding")
    // ===== 构造：new(slot, texture[, access]) =====
    b.constructor {
        args => ComputeTextureBinding(prebindInt(args, 0, default: 0),
            prebindAs<StorageTexture>(args, 1), access: prebindGfxAccess(prebindInt(args, 2, default: 1)))
    }
    // ===== 属性 =====
    b.property("slot", getter: Some({ref => LuaValue.of(ref.cast<ComputeTextureBinding>().slot)}),
        setter: Some({ref, v => ref.cast<ComputeTextureBinding>().slot = v.intValue()}))
    b.property("texture",
        getter: Some({ref => prebindRegister(ref.cast<ComputeTextureBinding>().texture,
            "three.renderers.common.StorageTexture")}),
        setter: Some({ref, v => ref.cast<ComputeTextureBinding>().texture = prebindAsValue<StorageTexture>(v)}))
    b.property("access",
        getter: Some({ref => LuaValue.of(Int64(ref.cast<ComputeTextureBinding>().access.value()))}),
        setter: Some({ref, v => ref.cast<ComputeTextureBinding>().access = prebindGfxAccess(v.intValue())}))
    b.install(vm)
}
