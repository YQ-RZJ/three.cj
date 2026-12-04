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
 * @file[zh-cn] renderers_common_gpuvertexstream GPU 顶点流派（GpuVertexAttribute /
 * GpuVertexStream）的 Lua 绑定（three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.common.GpuVertexAttribute / GpuVertexStream 绑定为 Lua 类型
 * @explain[zh-cn]
 * - GpuVertexAttribute：构造 new([floatCount, semanticIndex])，默认 4 / 0；两个属性均可读写。
 * - GpuVertexStream：构造 new(buffer[, stride, attributes, instanceCount])。buffer 为已注册的
 *   StorageBuffer 对象（承载 compute 写入的每实例数据）；stride 默认 16，须为 16 的整数倍；
 *   attributes 为 GpuVertexAttribute 对象数组；instanceCount 默认 0（0 表示本帧不绘制）。
 *   属性：buffer（读写）/ attributes（读写，对象数组）/ stride（只读）/ instanceCount（读写）/
 *   gpuBufferHandle（只读，返回注册为 GfxVertexBufferHandle 的对象，可用于有效性检查）。
 * 声明到几何体上使用 BufferGeometry.setGpuVertexStream(stream[, slot])。
 *
 * @file[en] renderers_common_gpuvertexstream  Lua bindings of the GPU vertex stream family
 * (GpuVertexAttribute / GpuVertexStream) (three.script.prebind)
 * @brief[en] Binds three.renderers.common.GpuVertexAttribute / GpuVertexStream as Lua types
 * @explain[en]
 * - GpuVertexAttribute: constructor new([floatCount, semanticIndex]) defaulting to 4 / 0; both
 *   properties are read-write.
 * - GpuVertexStream: constructor new(buffer[, stride, attributes, instanceCount]). buffer is a
 *   registered StorageBuffer object carrying the compute-written per-instance data; stride
 *   defaults to 16 and must be a multiple of 16; attributes is an array of GpuVertexAttribute
 *   objects; instanceCount defaults to 0 (0 means no draw this frame). Properties: buffer
 *   (read-write) / attributes (read-write object array) / stride (read-only) / instanceCount
 *   (read-write) / gpuBufferHandle (read-only, registered as a GfxVertexBufferHandle object,
 *   useful for validity checks).
 * Declare it on a geometry with BufferGeometry.setGpuVertexStream(stream[, slot]).
 */
package three.script.prebind

import three.renderers.common.GpuVertexAttribute
import three.renderers.common.GpuVertexStream
import three.renderers.common.StorageBuffer
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 将 GpuVertexAttribute 数组转为 Lua 对象数组
 * @param[zh-cn] items 属性描述数组
 * @return[zh-cn] Lua 数组值
 *
 * @brief[en] Converts a GpuVertexAttribute array into a Lua object array
 * @param[en] items The attribute descriptor array
 * @return[en] The Lua array value
 */
internal func _prebindGpuVertexAttributeArrayToLua(items: Array<GpuVertexAttribute>): LuaValue {
    let n = items.size
    var out = Array<LuaValue>(n, {_ => LuaValue.Nil})
    for (i in 0..n) {
        out[i] = prebindRegister(items[i], "three.renderers.common.GpuVertexAttribute")
    }
    return LuaValue.Array(out)
}

/**
 * @brief[zh-cn] 安装 GpuVertexAttribute 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.GpuVertexAttribute）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of GpuVertexAttribute
 * @param[en] vm The target virtual machine (class table at three.renderers.common.GpuVertexAttribute)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installGpuVertexAttribute(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.GpuVertexAttribute")
    // ===== 构造（floatCount 默认 4，semanticIndex 默认 0） =====
    b.constructor {
        args => GpuVertexAttribute(floatCount: prebindInt(args, 0, default: 4),
            semanticIndex: prebindInt(args, 1, default: 0))
    }
    // ===== 属性 =====
    b.property("floatCount", getter: Some({ref => LuaValue.of(ref.cast<GpuVertexAttribute>().floatCount)}),
        setter: Some({ref, v => ref.cast<GpuVertexAttribute>().floatCount = v.intValue()}))
    b.property("semanticIndex",
        getter: Some({ref => LuaValue.of(ref.cast<GpuVertexAttribute>().semanticIndex)}),
        setter: Some({ref, v => ref.cast<GpuVertexAttribute>().semanticIndex = v.intValue()}))
    b.install(vm)
}

/**
 * @brief[zh-cn] 安装 GpuVertexStream 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.GpuVertexStream）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of GpuVertexStream
 * @param[en] vm The target virtual machine (class table at three.renderers.common.GpuVertexStream)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installGpuVertexStream(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.GpuVertexStream")
    // ===== 构造：new(buffer[, stride, attributes, instanceCount]) =====
    b.constructor {
        args => GpuVertexStream(buffer: prebindAs<StorageBuffer>(args, 0),
            stride: prebindInt(args, 1, default: 16),
            attributes: prebindObjList<GpuVertexAttribute>(vm, args, 2).toArray(),
            instanceCount: prebindInt(args, 3, default: 0))
    }
    // ===== 属性 =====
    b.property("buffer", getter: Some({
        ref => prebindRegister(ref.cast<GpuVertexStream>().buffer, "three.renderers.common.StorageBuffer")
    }), setter: Some({ref, v => ref.cast<GpuVertexStream>().buffer = prebindAsValue<StorageBuffer>(v)}))
    b.property("attributes", getter: Some({
        ref => _prebindGpuVertexAttributeArrayToLua(ref.cast<GpuVertexStream>().attributes)
    }), setter: Some({ref, v =>
        ref.cast<GpuVertexStream>().attributes =
            prebindObjList<GpuVertexAttribute>(vm, [v], 0).toArray()
    }))
    b.property("stride", getter: Some({ref => LuaValue.of(ref.cast<GpuVertexStream>().stride)}))
    b.property("instanceCount", getter: Some({ref => LuaValue.of(ref.cast<GpuVertexStream>().instanceCount)}),
        setter: Some({ref, v => ref.cast<GpuVertexStream>().instanceCount = v.intValue()}))
    b.property("gpuBufferHandle", getter: Some({
        ref => prebindRegister(ref.cast<GpuVertexStream>().gpuBufferHandle,
            "three.renderers.common.GfxVertexBufferHandle")
    }))
    b.install(vm)
}
