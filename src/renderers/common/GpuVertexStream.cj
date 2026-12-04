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
 * @file[zh-cn] GPU 顶点流
 * @brief[zh-cn] GPU 顶点流描述类：把 compute 写入的 StorageBuffer 声明为每实例数据流
 * @explain[zh-cn] 用于 GPU 粒子等"GPU 生成数据"的实例化绘制：BufferGeometry 通过
 * setGpuVertexStream 声明一个（或多个）GPU 顶点流，数据完全位于 compute 写入的
 * StorageBuffer 中（不做 CPU 上传）。绘制时后端把该缓冲作为每实例数据流绑定，
 * 并按 instanceCount 提交实例化绘制。
 *
 * bgfx 后端说明：实例数据走 bgfx 的 instance data buffer 通道。D3D11 后端会把它
 * 绑定到顶点流 1（PER_INSTANCE_DATA，步长取自本类 stride），顶点着色器以
 * `i_dataN`（HLSL 语义 TEXCOORD(31-N)）读取第 N 个 vec4。因此 attributes 的
 * semanticIndex 从 0 开始表示实例数据槽 i_data{index}；每个槽在 D3D11 中固定为
 * 一个 vec4（16 字节），floatCount 小于 4 时剩余分量被忽略，stride 须为槽数的
 * 16 字节倍。
 *
 * @file[en] GPU vertex stream
 * @brief[en] GPU vertex stream descriptor: declares a compute-written StorageBuffer as the per-instance data stream
 * @explain[en] Used for instanced drawing of GPU-generated data such as GPU particles:
 * BufferGeometry declares one (or more) GPU vertex streams through setGpuVertexStream,
 * and the data lives entirely in the compute-written StorageBuffer (no CPU upload).
 * At draw time the backend binds that buffer as the per-instance data stream and
 * submits an instanced draw with instanceCount.
 *
 * bgfx backend note: instance data goes through bgfx's instance data buffer path. The
 * D3D11 backend binds it to vertex stream 1 (PER_INSTANCE_DATA, stride taken from this
 * class's stride) and the vertex shader reads the N-th vec4 as `i_dataN` (HLSL semantic
 * TEXCOORD(31-N)). The attributes' semanticIndex is therefore a 0-based instance data
 * slot i_data{index}; each slot is fixed to one vec4 (16 bytes) on D3D11, a floatCount
 * below 4 leaves the remaining components unused, and stride must be a multiple of 16
 * bytes per slot.
 */
package three.renderers.common

import three.renderers._gfx.GfxVertexBufferHandle
public import three.renderers._interfaces.IGpuVertexStream

/**
 * @brief[zh-cn] GPU 顶点流属性描述
 * @explain[zh-cn] 描述实例数据中的一个属性槽：floatCount 为分量数（1..4），
 * semanticIndex 为槽索引（从 0 开始，对应 i_data{index} / TEXCOORD(31-index)）。
 *
 * @brief[en] GPU vertex stream attribute descriptor
 * @explain[en] Describes one attribute slot in the instance data: floatCount is the
 * component count (1..4), semanticIndex is the slot index (0-based, mapping to
 * i_data{index} / TEXCOORD(31-index)).
 */
public class GpuVertexAttribute {
    /**
     * @brief[zh-cn] 分量数（1..4）
     *
     * @brief[en] Component count (1..4)
     */
    public var floatCount: Int64

    /**
     * @brief[zh-cn] 实例数据槽索引（从 0 开始）
     *
     * @brief[en] Instance data slot index (0-based)
     */
    public var semanticIndex: Int64

    /**
     * @brief[zh-cn] 构造属性描述
     * @param[zh-cn] floatCount 分量数（1..4）
     * semanticIndex 实例数据槽索引（从 0 开始）
     *
     * @brief[en] Constructs an attribute descriptor
     * @param[en] floatCount Component count (1..4)
     * semanticIndex Instance data slot index (0-based)
     */
    public init(floatCount!: Int64 = 4, semanticIndex!: Int64 = 0) {
        this.floatCount = floatCount
        this.semanticIndex = semanticIndex
    }
}

/**
 * @brief[zh-cn] GPU 顶点流描述类
 * @explain[zh-cn] 见文件头说明：buffer 为 compute 写入的存储缓冲，stride 为每实例
 * 字节步长，attributes 为槽声明，instanceCount 为本帧实例数。
 *
 * @brief[en] GPU vertex stream descriptor
 * @explain[en] See the file header: buffer is the compute-written storage buffer,
 * stride is the per-instance byte stride, attributes are the slot declarations and
 * instanceCount is the instance count of the current frame.
 */
public class GpuVertexStream <: IGpuVertexStream {
    /**
     * @brief[zh-cn] 承载每实例数据的存储缓冲（GPU 数据由 compute 写入）
     *
     * @brief[en] Storage buffer carrying the per-instance data (GPU data written by compute)
     */
    public var buffer: StorageBuffer

    /**
     * @brief[zh-cn] 每实例字节步长（16 的整数倍）
     *
     * @brief[en] Per-instance byte stride (a multiple of 16)
     */
    private var _stride: Int64

    /**
     * @brief[zh-cn] 本帧实例数（可逐帧修改）
     *
     * @brief[en] Instance count of the current frame (may change every frame)
     */
    private var _instanceCount: Int64

    /**
     * @brief[zh-cn] 属性槽声明（按声明顺序）
     *
     * @brief[en] Attribute slot declarations (in declaration order)
     */
    public var attributes: Array<GpuVertexAttribute>

    /**
     * @brief[zh-cn] 每实例字节步长（16 的整数倍）
     *
     * @brief[en] Per-instance byte stride (a multiple of 16)
     */
    public prop stride: Int64 {
        get() {
            this._stride
        }
    }

    /**
     * @brief[zh-cn] 本帧实例数（可逐帧修改；0 表示本帧不绘制）
     *
     * @brief[en] Instance count of the current frame (may change every frame; 0 means no draw this frame)
     */
    public mut prop instanceCount: Int64 {
        get() {
            this._instanceCount
        }
        set(count) {
            this._instanceCount = count
        }
    }

    /**
     * @brief[zh-cn] 构造 GPU 顶点流
     * @param[zh-cn] buffer 承载每实例数据的存储缓冲
     * stride 每实例字节步长（16 的整数倍）
     * attributes 属性槽声明
     * instanceCount 本帧实例数，默认 0（0 表示本帧不绘制）
     *
     * @brief[en] Constructs a GPU vertex stream
     * @param[en] buffer Storage buffer carrying the per-instance data
     * stride Per-instance byte stride (a multiple of 16)
     * attributes Attribute slot declarations
     * instanceCount Instance count of the current frame, default 0 (0 means no draw this frame)
     */
    public init(buffer!: StorageBuffer, stride!: Int64 = 16, attributes!: Array<GpuVertexAttribute> = [],
        instanceCount!: Int64 = 0) {
        this.buffer = buffer
        this._stride = stride
        this.attributes = attributes
        this._instanceCount = instanceCount
    }

    /**
     * @brief[zh-cn] 承载实例数据的 GPU 顶点缓冲句柄（取自存储缓冲当前句柄）
     *
     * @brief[en] GPU vertex buffer handle carrying the instance data (taken from the
     * storage buffer's current handle)
     */
    public prop gpuBufferHandle: GfxVertexBufferHandle {
        get() {
            this.buffer._handle
        }
    }
}
