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
 * @file[zh-cn] GPU 顶点流接口
 * @brief[zh-cn] GPU 顶点流（数据由 compute 写入的实例数据流）的只读契约
 * @explain[zh-cn] BufferGeometry 需要保存 GPU 顶点流，但 three.renderers.common
 * 已导入 three.renderers.geometry（构造/渲染编排），若 geometry 反向导入 common
 * 会形成包循环依赖。故把契约收纳到 _interfaces 包，由描述类 GpuVertexStream
 * （common 包）实现、由 common 包重导出，geometry 仅依赖本接口。
 *
 * @file[en] GPU vertex stream interface
 * @brief[en] Read-only contract of a GPU vertex stream (instance data written by compute)
 * @explain[en] BufferGeometry must store GPU vertex streams, but three.renderers.common
 * already imports three.renderers.geometry (construction/render orchestration); a reverse
 * import from geometry would create a package dependency cycle. The contract therefore
 * lives in the _interfaces package, is implemented by the GpuVertexStream descriptor
 * (common package) and re-exported there, so geometry only depends on this interface.
 *
 * @package three
 */
protected package three.renderers._interfaces

import three.renderers._gfx.GfxVertexBufferHandle

/**
 * @brief[zh-cn] GPU 顶点流接口：每实例数据由计算着色器写入 GPU 缓冲，绘制时作为实例数据流绑定
 * @explain[zh-cn] 实现方（GpuVertexStream）同时持有 StorageBuffer 与布局声明；本接口
 * 仅暴露绘制所需的步长、实例数与 GPU 句柄，避免 BufferGeometry 依赖具体描述类。
 *
 * @brief[en] GPU vertex stream interface: per-instance data is written by a compute
 * shader into a GPU buffer and bound as the instance data stream at draw time
 * @explain[en] The implementation (GpuVertexStream) holds the StorageBuffer and the
 * layout declaration; this interface exposes only the stride, instance count and GPU
 * handle needed by the draw path, so BufferGeometry does not depend on the concrete class.
 */
public interface IGpuVertexStream {
    /**
     * @brief[zh-cn] 每实例字节步长（16 的整数倍）
     *
     * @brief[en] Per-instance byte stride (a multiple of 16)
     */
    prop stride: Int64

    /**
     * @brief[zh-cn] 本帧实例数（可逐帧修改）
     *
     * @brief[en] Instance count of the current frame (may change every frame)
     */
    mut prop instanceCount: Int64

    /**
     * @brief[zh-cn] 承载实例数据的 GPU 顶点缓冲句柄（由 StorageBuffer 提供）
     *
     * @brief[en] GPU vertex buffer handle carrying the instance data (provided by StorageBuffer)
     */
    prop gpuBufferHandle: GfxVertexBufferHandle
}
