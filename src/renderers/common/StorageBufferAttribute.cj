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
 * @file[zh-cn] 存储缓冲属性
 * @brief[zh-cn] 存储缓冲属性类，用于 GPU 计算的缓冲属性存储资源
 * @explain[zh-cn] StorageBufferAttribute 继承自 StorageBuffer，语义上是
 * "作为几何属性使用的存储缓冲"；数据与 GPU 句柄管理完全复用父类。仓颉：nodes
 * 包已移除，IChainValue 不再实现。
 *
 * @file[en] Storage Buffer Attribute
 * @brief[en] Storage buffer attribute class, used for GPU compute buffer attribute storage resources
 * @explain[en] StorageBufferAttribute extends StorageBuffer and semantically is a
 * "storage buffer used as a geometry attribute"; data and GPU handle management are
 * fully inherited. Cangjie: nodes package removed, IChainValue no longer implemented.
 */
package three.renderers.common

/**
 * @brief[zh-cn] 存储缓冲属性类
 * @explain[zh-cn] 继承 StorageBuffer，用于 GPU 计算管线的缓冲属性存储资源。
 *
 * @brief[en] Storage buffer attribute class
 * @explain[en] Extends StorageBuffer, used for GPU compute pipeline buffer attribute storage resources.
 */
public open class StorageBufferAttribute <: StorageBuffer {

    /**
     * @brief[zh-cn] 构造器（转发父类参数）
     * @param[zh-cn] data 初始字节数据
     * readOnly 是否只读
     *
     * @brief[en] Constructor (forwards parent parameters)
     * @param[en] data Initial byte data
     * readOnly Whether read-only
     */
    public init(data!: Array<UInt8> = [], readOnly!: Bool = false) {
        super(data: data, readOnly: readOnly)
    }
}
