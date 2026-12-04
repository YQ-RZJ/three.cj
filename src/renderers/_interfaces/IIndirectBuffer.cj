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
 * @file[zh-cn] GPU 间接绘制缓冲接口
 * @brief[zh-cn] GPU 间接绘制缓冲（draw 参数由 compute 写入）的只读契约
 * @explain[zh-cn] BufferGeometry 需要保存间接绘制缓冲，但 three.renderers.common
 * 已导入 three.renderers.geometry，若 geometry 反向导入 common 会形成包循环依赖。
 * 故把契约收纳到 _interfaces 包，由实现类 IndirectBuffer（common 包）实现、由
 * common 包重导出，geometry 仅依赖本接口（与 IGpuVertexStream 同款约定）。
 *
 * @file[en] GPU indirect draw buffer interface
 * @brief[en] Read-only contract of a GPU indirect draw buffer (draw arguments written by compute)
 * @explain[en] BufferGeometry must store the indirect draw buffer, but three.renderers.common
 * already imports three.renderers.geometry; a reverse import from geometry would create a
 * package dependency cycle. The contract therefore lives in the _interfaces package, is
 * implemented by IndirectBuffer (common package) and re-exported there, so geometry only
 * depends on this interface (the same convention as IGpuVertexStream).
 *
 * @package three
 */
protected package three.renderers._interfaces

import three.renderers._gfx.GfxIndirectBufferHandle

/**
 * @brief[zh-cn] GPU 间接绘制缓冲接口：draw 参数（索引数/实例数等）由计算着色器写入
 * @explain[zh-cn] 实现方（IndirectBuffer）持后端句柄与生命周期；本接口仅暴露绘制所需
 * 的 draw 数量与 GPU 句柄，避免 BufferGeometry 依赖具体实现类。
 *
 * @brief[en] GPU indirect draw buffer interface: draw arguments (index count, instance
 * count, etc.) are written by a compute shader
 * @explain[en] The implementation (IndirectBuffer) owns the backend handle and its
 * lifetime; this interface exposes only the draw count and GPU handle needed by the draw
 * path, so BufferGeometry does not depend on the concrete class.
 */
public interface IIndirectBuffer {
    /**
     * @brief[zh-cn] 缓冲承载的 draw 参数条目数（每条目按后端间接绘制步长布局）
     *
     * @brief[en] Number of draw argument entries the buffer carries (one entry per backend
     * indirect draw stride)
     */
    prop drawCount: Int64

    /**
     * @brief[zh-cn] 后端 GPU 句柄（绘制时以 submitIndirect 提交）
     *
     * @brief[en] Backend GPU handle (submitted via submitIndirect at draw time)
     */
    prop gpuHandle: GfxIndirectBufferHandle
}
