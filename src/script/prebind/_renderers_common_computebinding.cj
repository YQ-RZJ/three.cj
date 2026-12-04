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
 * @file[zh-cn] renderers_common_computebinding 计算绑定 ComputeBinding 的 Lua 绑定
 * （three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.common.ComputeBinding 绑定为 Lua 类型
 * @explain[zh-cn] 覆盖构造 new(slot, buffer) 与 slot（读写）/ buffer（读写，StorageBuffer
 * 注册对象）属性；用于 ThreeRenderer.compute 的 bindings 数组。
 *
 * @file[en] renderers_common_computebinding  Lua binding of the compute binding ComputeBinding
 * (three.script.prebind)
 * @brief[en] Binds three.renderers.common.ComputeBinding as a Lua type
 * @explain[en] Covers the constructor new(slot, buffer) and the slot (read-write) / buffer
 * (read-write, a registered StorageBuffer object) properties; used in the bindings array of
 * ThreeRenderer.compute.
 */
package three.script.prebind

import three.renderers.common.ComputeBinding
import three.renderers.common.StorageBuffer
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 安装 ComputeBinding 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.ComputeBinding）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of ComputeBinding
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.common.ComputeBinding)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installComputeBinding(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.ComputeBinding")
    // ===== 构造 =====
    b.constructor {
        args => ComputeBinding(prebindInt(args, 0), prebindAs<StorageBuffer>(args, 1))
    }
    // ===== 属性 =====
    b.property("slot", getter: Some({ref => LuaValue.of(ref.cast<ComputeBinding>().slot)}),
        setter: Some({ref, v => ref.cast<ComputeBinding>().slot = v.intValue()}))
    b.property("buffer", getter: Some({
        ref => prebindRegister(ref.cast<ComputeBinding>().buffer, "three.renderers.common.StorageBuffer")
    }), setter: Some({ref, v => ref.cast<ComputeBinding>().buffer = prebindAsValue<StorageBuffer>(v)}))
    b.install(vm)
}
