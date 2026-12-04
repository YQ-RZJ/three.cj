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
 * @file[zh-cn] renderers_common_indirectbuffer GPU 间接绘制缓冲的 Lua 绑定（three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.common.IndirectBuffer 绑定为 Lua 类型
 * @explain[zh-cn]
 * - 构造：new([drawCount])，drawCount 为缓冲承载的 draw 参数条目数，默认 1；
 * - 属性：drawCount（只读）/ gpuHandle（只读，返回注册为 GfxIndirectBufferHandle 的对象，
 *   可用于有效性检查）/ releasable（只读）；
 * - 方法：release()（幂等，返回本次是否真正释放）。
 * draw 参数内容（indexCount / instanceCount 等）由 compute 着色器写入，CPU 不填充；
 * 声明到几何体上使用 BufferGeometry.setGpuIndirect(indirect)，并在
 * renderer.compute(..., indirect: indirect) 时绑定到计算槽位。
 *
 * @file[en] renderers_common_indirectbuffer  Lua binding of the GPU indirect draw buffer (three.script.prebind)
 * @brief[en] Binds three.renderers.common.IndirectBuffer as a Lua type
 * @explain[en]
 * - Constructor: new([drawCount]); drawCount is the number of draw argument entries the buffer
 *   carries, default 1;
 * - Properties: drawCount (read-only) / gpuHandle (read-only, registered as a
 *   GfxIndirectBufferHandle object, useful for validity checks) / releasable (read-only);
 * - Method: release() (idempotent, returns whether this call actually released).
 * The draw arguments (indexCount / instanceCount, etc.) are written by the compute shader, the
 * CPU never fills them. Declare it on a geometry with BufferGeometry.setGpuIndirect(indirect) and
 * bind it to a compute stage via renderer.compute(..., indirect: indirect).
 */
package three.script.prebind

import three.renderers.common.IndirectBuffer
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 安装 IndirectBuffer 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.IndirectBuffer）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of IndirectBuffer
 * @param[en] vm The target virtual machine (class table at three.renderers.common.IndirectBuffer)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installIndirectBuffer(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.IndirectBuffer")
    // ===== 构造（drawCount 默认 1） =====
    b.constructor {
        args => IndirectBuffer(drawCount: prebindInt(args, 0, default: 1))
    }
    // ===== 属性 =====
    b.property("drawCount", getter: Some({ref => LuaValue.of(ref.cast<IndirectBuffer>().drawCount)}))
    b.property("gpuHandle", getter: Some({
        ref => prebindRegister(ref.cast<IndirectBuffer>().gpuHandle,
            "three.renderers.common.GfxIndirectBufferHandle")
    }))
    // ===== IReleasable =====
    b.property("releasable", getter: Some({ref => LuaValue.of(ref.cast<IndirectBuffer>().releasable)}))
    b.method("release") {
        ref, _ => [LuaValue.of(ref.cast<IndirectBuffer>().release())]
    }
    b.install(vm)
}
