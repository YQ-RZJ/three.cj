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
 * @file[zh-cn] renderers_preprocessing_passutils pass 编组工具类 PassUtils 的 Lua 绑定
 * （three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.preprocessing.PassUtils 绑定为 Lua 类型
 * @explain[zh-cn] 绑定全部四个静态编组方法（staticMethod）：
 *         - writeFloats(dst, values, count)：Float64 数组按 Float32 写入 PtrArray<Float32>；
 *         - writeFloatsToBytes(dst, values, count)：Float64 数组按 Float32 写入 PtrArray<UInt8>；
 *         - writeUInt16Bytes(dst, values, count)：UInt16 数组按小端写入 PtrArray<UInt8>；
 *         - writeUInt8Bytes(dst, values, count)：UInt8 数组写入 PtrArray<UInt8>。
 *         dst 缓冲经对象注册通道往返（Lua 侧持有由引擎创建并注册的 PtrArray 对象，按 id 引用）；
 *         values 以普通 Lua 数组传入。全部为纯内存操作，不触达渲染后端，可在任何阶段安全调用。
 *
 * @file[en] renderers_preprocessing_passutils  Lua binding of the pass marshalling utility class
 * PassUtils (three.script.prebind)
 * @brief[en] Binds three.renderers.preprocessing.PassUtils
 * @explain[en] Binds all four static marshalling methods (staticMethod):
 *         - writeFloats(dst, values, count): writes a Float64 array as Float32 into
 *           PtrArray<Float32>;
 *         - writeFloatsToBytes(dst, values, count): writes a Float64 array as Float32 into
 *           PtrArray<UInt8>;
 *         - writeUInt16Bytes(dst, values, count): writes a UInt16 array as little-endian bytes
 *           into PtrArray<UInt8>;
 *         - writeUInt8Bytes(dst, values, count): writes a UInt8 array into PtrArray<UInt8>.
 *         The dst buffer round-trips through the object registry (Lua holds engine-created,
 *         registered PtrArray objects referenced by id); values arrive as plain Lua arrays.
 *         All are pure memory operations that never touch the render backend and are safe at any
 *         stage.
 */
package three.script.prebind

import three.renderers.preprocessing.PassUtils
import three.utils.memory.PtrArray
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 读取 Lua 数组参数为 UInt8 数组
 * @param[zh-cn] vm 目标虚拟机
 * @param[zh-cn] args 请求参数
 * @param[zh-cn] idx 参数下标（0 基）
 * @return[zh-cn] UInt8 数组
 *
 * @brief[en] Reads a Lua array argument as a UInt8 array
 * @param[en] vm The target virtual machine
 * @param[en] args The request arguments
 * @param[en] idx The 0-based argument index
 * @return[en] The UInt8 array
 */
internal func _prebindUInt8Array(vm: LuaVM, args: Array<LuaValue>, idx: Int64): Array<UInt8> {
    let elems = prebindArray(vm, args, idx)
    let n = elems.size
    var out = Array<UInt8>(n, {_ => 0u8})
    for (i in 0..n) {
        out[i] = UInt8(elems[i].numberValue())
    }
    return out
}

/**
 * @brief[zh-cn] 读取 Lua 数组参数为 UInt16 数组
 * @param[zh-cn] vm 目标虚拟机
 * @param[zh-cn] args 请求参数
 * @param[zh-cn] idx 参数下标（0 基）
 * @return[zh-cn] UInt16 数组
 *
 * @brief[en] Reads a Lua array argument as a UInt16 array
 * @param[en] vm The target virtual machine
 * @param[en] args The request arguments
 * @param[en] idx The 0-based argument index
 * @return[en] The UInt16 array
 */
internal func _prebindUInt16Array(vm: LuaVM, args: Array<LuaValue>, idx: Int64): Array<UInt16> {
    let elems = prebindArray(vm, args, idx)
    let n = elems.size
    var out = Array<UInt16>(n, {_ => 0u16})
    for (i in 0..n) {
        out[i] = UInt16(elems[i].numberValue())
    }
    return out
}

/**
 * @brief[zh-cn] 安装 PassUtils 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.preprocessing.PassUtils）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of PassUtils
 * @param[en] vm The target virtual machine (class table at three.renderers.preprocessing.PassUtils)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installPassUtils(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.preprocessing.PassUtils")
    b.staticMethod("writeFloats") {
        args =>
            PassUtils.writeFloats(prebindAs<PtrArray<Float32>>(args, 0), prebindFloatArray(vm, args, 1),
                prebindInt(args, 2))
            Array<LuaValue>()
    }
    b.staticMethod("writeFloatsToBytes") {
        args =>
            PassUtils.writeFloatsToBytes(prebindAs<PtrArray<UInt8>>(args, 0), prebindFloatArray(vm, args, 1),
                prebindInt(args, 2))
            Array<LuaValue>()
    }
    b.staticMethod("writeUInt16Bytes") {
        args =>
            PassUtils.writeUInt16Bytes(prebindAs<PtrArray<UInt8>>(args, 0), _prebindUInt16Array(vm, args, 1),
                prebindInt(args, 2))
            Array<LuaValue>()
    }
    b.staticMethod("writeUInt8Bytes") {
        args =>
            PassUtils.writeUInt8Bytes(prebindAs<PtrArray<UInt8>>(args, 0), _prebindUInt8Array(vm, args, 1),
                prebindInt(args, 2))
            Array<LuaValue>()
    }
    b.install(vm)
}
