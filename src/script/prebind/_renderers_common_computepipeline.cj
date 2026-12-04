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
 * @file[zh-cn] renderers_common_computepipeline 计算管线 ComputePipeline 的 Lua 绑定
 * （three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.common.ComputePipeline 绑定为 Lua 类型
 * @explain[zh-cn] 覆盖构造 new()（workgroup 默认 64/1/1）、computeShader / defines /
 * workgroupX / workgroupY / workgroupZ 读写属性，以及 setShader(code[, defines]) 与
 * dispatchGroups(count)（返回 {x, y, z} 组数数组，按 workgroup 尺寸向上取整）。
 *
 * @file[en] renderers_common_computepipeline  Lua binding of the compute pipeline ComputePipeline
 * (three.script.prebind)
 * @brief[en] Binds three.renderers.common.ComputePipeline as a Lua type
 * @explain[en] Covers the constructor new() (workgroup defaults to 64/1/1), the read-write
 * computeShader / defines / workgroupX / workgroupY / workgroupZ properties, setShader(code[,
 * defines]) and dispatchGroups(count) (returns a {x, y, z} group-count array rounded up by the
 * workgroup size).
 */
package three.script.prebind

import three.renderers.common.ComputePipeline
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 安装 ComputePipeline 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.ComputePipeline）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of ComputePipeline
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.common.ComputePipeline)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installComputePipeline(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.ComputePipeline")
    // ===== 构造 =====
    b.constructor {_ => ComputePipeline()}
    // ===== 属性 =====
    b.property("computeShader", getter: Some({ref => LuaValue.of(ref.cast<ComputePipeline>().computeShader)}),
        setter: Some({ref, v => ref.cast<ComputePipeline>().computeShader = v.stringValue()}))
    b.property("defines", getter: Some({ref => LuaValue.of(ref.cast<ComputePipeline>().defines)}),
        setter: Some({ref, v => ref.cast<ComputePipeline>().defines = prebindStrArray(vm, [v], 0)}))
    b.property("workgroupX", getter: Some({ref => LuaValue.of(ref.cast<ComputePipeline>().workgroupX)}),
        setter: Some({ref, v => ref.cast<ComputePipeline>().workgroupX = v.intValue()}))
    b.property("workgroupY", getter: Some({ref => LuaValue.of(ref.cast<ComputePipeline>().workgroupY)}),
        setter: Some({ref, v => ref.cast<ComputePipeline>().workgroupY = v.intValue()}))
    b.property("workgroupZ", getter: Some({ref => LuaValue.of(ref.cast<ComputePipeline>().workgroupZ)}),
        setter: Some({ref, v => ref.cast<ComputePipeline>().workgroupZ = v.intValue()}))
    // ===== 着色器与派发 =====
    b.method("setShader") {
        ref, args =>
            ref.cast<ComputePipeline>().setShader(prebindStr(args, 0), defines: prebindStrArray(vm, args, 1))
            Array<LuaValue>()
    }
    b.method("dispatchGroups") {
        ref, args =>
            let (gx, gy, gz) = ref.cast<ComputePipeline>().dispatchGroups(prebindInt(args, 0))
            [LuaValue.Array([LuaValue.of(gx), LuaValue.of(gy), LuaValue.of(gz)])]
    }
    b.install(vm)
}
