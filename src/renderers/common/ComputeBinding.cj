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
 * @file[zh-cn] 计算绑定
 * @brief[zh-cn] 计算着色器的存储缓冲绑定描述
 * @explain[zh-cn] ComputeBinding 把一个 StorageBuffer 绑定到计算着色器的
 * 存储缓冲槽位（slot 从 0 起，对应后端 setComputeStorageBuffer 的 stage）。
 *
 * @file[en] Compute binding
 * @brief[en] Storage buffer binding description for compute shaders
 * @explain[en] ComputeBinding binds a StorageBuffer to a compute shader storage
 * buffer slot (slot starts at 0, corresponding to the backend
 * setComputeStorageBuffer stage argument).
 */
package three.renderers.common

/**
 * @brief[zh-cn] 计算绑定
 * @explain[zh-cn] 存储缓冲槽位 + 缓冲对象。
 *
 * @brief[en] Compute binding
 * @explain[en] Storage buffer slot plus the buffer object.
 */
public class ComputeBinding {
    /**
     * @brief[zh-cn] 存储缓冲槽位（从 0 起）
     *
     * @brief[en] Storage buffer slot (starting from 0)
     */
    public var slot: Int64

    /**
     * @brief[zh-cn] 绑定的存储缓冲
     *
     * @brief[en] Bound storage buffer
     */
    public var buffer: StorageBuffer

    /**
     * @brief[zh-cn] 构造计算绑定
     * @param[zh-cn] slot 存储缓冲槽位
     * buffer 存储缓冲对象
     *
     * @brief[en] Constructs a compute binding
     * @param[en] slot Storage buffer slot
     * buffer Storage buffer object
     */
    public init(slot: Int64, buffer: StorageBuffer) {
        this.slot = slot
        this.buffer = buffer
    }
}
