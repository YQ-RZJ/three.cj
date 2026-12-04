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
 * @file[zh-cn] renderers_common_storagebuffer 存储缓冲 StorageBuffer 族（含
 * StorageBufferAttribute）的 Lua 绑定（three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.common.StorageBuffer / StorageBufferAttribute 绑定为 Lua 类型
 * @explain[zh-cn] 两个类共用同一套成员，由 _installStorageBufferMembers 统一登记到各自的
 * metatable（绑定层无 __index 继承链，子类需重复登记基类成员）。
 * - 构造：new([data, readOnly])，data 为字节数值表，readOnly 默认 false；
 * - 属性：data（Lua 数值表 ↔ Array<UInt8>，写入等价于 setData，同步 byteSize 与
 *   needsUpdate）/ byteSize（只读）/ readOnly / needsUpdate（读写）；
 * - 方法：setData(bytes) / markNeedsUpdate() / release()（幂等，返回本次是否真正释放），
 *   以及只读 releasable（两个类都实现 IReleasable）。
 *
 * @file[en] renderers_common_storagebuffer  Lua bindings of the StorageBuffer family
 * (including StorageBufferAttribute) (three.script.prebind)
 * @brief[en] Binds three.renderers.common.StorageBuffer / StorageBufferAttribute as Lua types
 * @explain[en] The two classes share one member set, registered by
 * _installStorageBufferMembers on each own metatable (the binding layer has no __index
 * inheritance chain, so subclasses repeat the base members).
 * - Constructor: new([data, readOnly]); data is a Lua number table, readOnly defaults to false;
 * - Properties: data (Lua number table <-> Array<UInt8>; writing is equivalent to setData and
 *   keeps byteSize / needsUpdate in sync) / byteSize (read-only) / readOnly / needsUpdate
 *   (read-write);
 * - Methods: setData(bytes) / markNeedsUpdate() / release() (idempotent, returns whether this
 *   call actually released), plus the read-only releasable (both classes implement IReleasable).
 */
package three.script.prebind

import three.renderers.common.StorageBuffer
import three.renderers.common.StorageBufferAttribute
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 登记 StorageBuffer 家族共有成员（属性 + 更新标记 + 释放）
 * @param[zh-cn] b 类绑定器（基类或子类）
 * @param[zh-cn] vm 目标虚拟机（Lua 表参数需经此读取）
 *
 * @brief[en] Registers the members shared by the StorageBuffer family
 * (properties + update flags + release)
 * @param[en] b The class binder (base class or subclass)
 * @param[en] vm The target virtual machine (needed to read Lua table arguments)
 */
internal func _installStorageBufferMembers(b: LuaClassBinder, vm: LuaVM): Unit {
    // ===== 属性 =====
    b.property("data", getter: Some({ref => prebindBytesToLua(ref.cast<StorageBuffer>().data)}),
        setter: Some({ref, v => ref.cast<StorageBuffer>().setData(prebindBytes(vm, [v], 0))}))
    b.property("byteSize", getter: Some({ref => LuaValue.of(ref.cast<StorageBuffer>().byteSize)}))
    b.property("readOnly", getter: Some({ref => LuaValue.of(ref.cast<StorageBuffer>().readOnly)}),
        setter: Some({ref, v => ref.cast<StorageBuffer>().readOnly = v.boolValue()}))
    b.property("needsUpdate", getter: Some({ref => LuaValue.of(ref.cast<StorageBuffer>().needsUpdate)}),
        setter: Some({ref, v => ref.cast<StorageBuffer>().needsUpdate = v.boolValue()}))
    // ===== 数据更新 =====
    b.method("setData") {
        ref, args =>
            ref.cast<StorageBuffer>().setData(prebindBytes(vm, args, 0))
            Array<LuaValue>()
    }
    b.method("markNeedsUpdate") {
        ref, _ =>
            ref.cast<StorageBuffer>().markNeedsUpdate()
            Array<LuaValue>()
    }
    // ===== IReleasable =====
    b.property("releasable", getter: Some({ref => LuaValue.of(ref.cast<StorageBuffer>().releasable)}))
    b.method("release") {
        ref, _ => [LuaValue.of(ref.cast<StorageBuffer>().release())]
    }
}

/**
 * @brief[zh-cn] 安装 StorageBuffer 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.StorageBuffer）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of StorageBuffer
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.common.StorageBuffer)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installStorageBuffer(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.StorageBuffer")
    // ===== 构造（data 默认空字节数组，readOnly 默认 false） =====
    b.constructor {
        args => StorageBuffer(data: prebindBytes(vm, args, 0), readOnly: prebindBool(args, 1))
    }
    _installStorageBufferMembers(b, vm)
    b.install(vm)
}

/**
 * @brief[zh-cn] 安装 StorageBufferAttribute 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.StorageBufferAttribute）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of StorageBufferAttribute
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.common.StorageBufferAttribute)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installStorageBufferAttribute(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.StorageBufferAttribute")
    b.constructor {
        args => StorageBufferAttribute(data: prebindBytes(vm, args, 0), readOnly: prebindBool(args, 1))
    }
    _installStorageBufferMembers(b, vm)
    b.install(vm)
}
