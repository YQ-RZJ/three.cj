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
 * @file[zh-cn] PassUtils pass 编组工具类
 * @brief[zh-cn] pass 实现通用的数据编组静态工具（Float64→Float32 / 字节序写入）
 * @explain[zh-cn] 供引擎核心 pass 与外部自定义 pass（含测试项目中的具体效果 pass）复用：
 *         - writeFloats：把 Float64 数组按 Float32 写入 PtrArray<Float32> 上传缓冲；
 *         - writeFloatsToBytes：把 Float64 数组按 Float32 写入 PtrArray<UInt8> 顶点缓冲；
 *         - writeUInt16Bytes：把 UInt16 数组按小端字节写入 UInt8 上传缓冲（索引缓冲区）；
 *         - writeUInt8Bytes：把 UInt8 数组写入 UInt8 上传缓冲（纹理初始数据）。
 *         全部为纯内存操作，不触达渲染后端，可在任何阶段安全调用。
 *
 * @file[en] PassUtils pass marshalling utility class
 * @brief[en] Static data-marshalling utilities shared by pass implementations
 * @explain[en] For engine-core passes and external custom passes (including the concrete effect
 *         passes in test projects):
 *         - writeFloats: writes a Float64 array as Float32 into a PtrArray<Float32> upload buffer;
 *         - writeFloatsToBytes: writes a Float64 array as Float32 into a PtrArray<UInt8> buffer;
 *         - writeUInt16Bytes: writes a UInt16 array as little-endian bytes into a UInt8 buffer
 *           (index buffers);
 *         - writeUInt8Bytes: writes a UInt8 array into a UInt8 buffer (texture initial data).
 *         All are pure memory operations that never touch the render backend and are safe at any
 *         stage.
 * @package three.renderers.preprocessing
 */
package three.renderers.preprocessing
import three.utils.memory.PtrArray

/**
 * @brief[zh-cn] pass 编组工具类（仅静态方法，无实例状态）
 *
 * @brief[en] Pass marshalling utilities (static methods only, no instance state)
 */
public class PassUtils {
    /**
     * @brief[zh-cn] 把 Float64 数值数组写成 Float32 到 PtrArray 上传缓冲
     * @param[zh-cn] dst 目标缓冲
     * @param[zh-cn] values 源数值数组
     * @param[zh-cn] count 写入元素个数
     *
     * @brief[en] Writes a Float64 numeric array as Float32 into a PtrArray upload buffer
     * @param[en] dst Target buffer
     * @param[en] values Source numeric array
     * @param[en] count Number of elements to write
     */
    public static func writeFloats(dst: PtrArray<Float32>, values: Array<Float64>, count: Int64): Unit {
        for (i in 0..count) {
            dst.set(i, Float32(values[i]))
        }
    }

    /**
     * @brief[zh-cn] 把 Float64 数值数组按 Float32 写入 UInt8 上传缓冲（顶点缓冲区）
     * @param[zh-cn] dst 目标字节缓冲
     * @param[zh-cn] values 源数值数组
     * @param[zh-cn] count 写入元素个数
     *
     * @brief[en] Writes a Float64 numeric array as Float32 into a UInt8 upload buffer (vertex buffer)
     * @param[en] dst Target byte buffer
     * @param[en] values Source numeric array
     * @param[en] count Number of elements to write
     */
    public static func writeFloatsToBytes(dst: PtrArray<UInt8>, values: Array<Float64>, count: Int64): Unit {
        unsafe {
            let p = CPointer<Float32>(dst.data())
            for (i in 0..count) {
                p.write(i, Float32(values[i]))
            }
        }
    }

    /**
     * @brief[zh-cn] 把 UInt16 数组按小端字节写入 UInt8 上传缓冲（索引缓冲区）
     * @param[zh-cn] dst 目标字节缓冲
     * @param[zh-cn] values 索引数组
     * @param[zh-cn] count 写入元素个数
     *
     * @brief[en] Writes a UInt16 array as little-endian bytes into a UInt8 upload buffer (index buffer)
     * @param[en] dst Target byte buffer
     * @param[en] values Index array
     * @param[en] count Number of elements to write
     */
    public static func writeUInt16Bytes(dst: PtrArray<UInt8>, values: Array<UInt16>, count: Int64): Unit {
        for (i in 0..count) {
            dst.set(i * 2, UInt8(values[i] & 0xFFu16))
            dst.set(i * 2 + 1, UInt8((values[i] >> 8) & 0xFFu16))
        }
    }

    /**
     * @brief[zh-cn] 把 UInt8 数组写入 UInt8 上传缓冲（纹理初始数据）
     * @param[zh-cn] dst 目标字节缓冲
     * @param[zh-cn] values 源字节数组
     * @param[zh-cn] count 写入元素个数
     *
     * @brief[en] Writes a UInt8 array into a UInt8 upload buffer (texture initial data)
     * @param[en] dst Target byte buffer
     * @param[en] values Source byte array
     * @param[en] count Number of elements to write
     */
    public static func writeUInt8Bytes(dst: PtrArray<UInt8>, values: Array<UInt8>, count: Int64): Unit {
        for (i in 0..count) {
            dst.set(i, values[i])
        }
    }
}
