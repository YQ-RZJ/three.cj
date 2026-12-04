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
 * @file[zh-cn] BgfxBackendGfxIndirect 后端抽象接口实现（间接绘制缓冲计算绑定域）
 * @brief[zh-cn] BgfxBackend 对间接绘制缓冲绑定到计算槽位的实现
 * @explain[zh-cn] 间接绘制缓冲的创建/销毁已在 BgfxBackendGfxResources 实现；本文件补上
 * 计算阶段的绑定：bgfx_set_compute_indirect_buffer_cj。bgfx 的间接缓冲以顶点缓冲
 * 句柄承载（IndirectBufferHandle 与 VertexBufferHandle 共用索引空间），每条 draw
 * 参数占 BGFX_CONFIG_DRAW_INDIRECT_STRIDE = 32 字节；compute 写入的是 D3D11 的
 * DrawIndexedInstancedIndirect 参数布局（indexCount / instanceCount / firstIndex /
 * baseVertex / firstInstance，共 20 字节，余下为对齐填充），非索引绘制则前 4 个
 * uint 为 vertexCount / instanceCount / firstVertex / firstInstance。
 * 全部调用经 gfxBackendExec 路由到 bgfx 命令线程。
 *
 * @file[en] BgfxBackendGfxIndirect backend abstraction interface implementation (indirect buffer compute binding domain)
 * @brief[en] BgfxBackend implementation for binding an indirect draw buffer to a compute stage
 * @explain[en] Creating/destroying indirect draw buffers is already implemented in
 * BgfxBackendGfxResources; this file adds the compute-stage binding:
 * bgfx_set_compute_indirect_buffer_cj. bgfx carries indirect buffers as vertex-buffer
 * handles (IndirectBufferHandle and VertexBufferHandle share the index space); each draw
 * argument entry occupies BGFX_CONFIG_DRAW_INDIRECT_STRIDE = 32 bytes. The compute shader
 * writes the D3D11 DrawIndexedInstancedIndirect argument layout (indexCount /
 * instanceCount / firstIndex / baseVertex / firstInstance, 20 bytes, the rest is padding);
 * for non-indexed draws the first four uints are vertexCount / instanceCount / firstVertex
 * / firstInstance. Every call routes through gfxBackendExec onto the bgfx command thread.
 *
 * @package three.renderers._bgfx
 */
protected package three.renderers._bgfx
import three._vendor.bgfx4cj.bgfx as bgfx
import three.renderers._gfx.*

extend BgfxBackend {
    /**
     * @brief[zh-cn] 绑定间接绘制缓冲到计算槽位（供 compute 着色器写入 draw 参数）
     * @param[zh-cn] stage 计算槽位（与存储缓冲共用同一 stage 空间）
     * handle 间接绘制缓冲句柄
     *
     * @brief[en] Binds an indirect draw buffer to a compute stage (so the compute shader
     * can write the draw arguments)
     * @param[en] stage Compute stage (shared with storage buffers)
     * handle Indirect draw buffer handle
     */
    public func setComputeIndirectBuffer(stage: UInt8, handle: GfxIndirectBufferHandle): Unit {
        if (!this.initialized) {
            return
        }
        gfxBackendExec.execSync({
            =>
                // Write 访问：draw 参数由 compute 写入，D3D11 据此选择原始（raw）UAV 视图，
                // 对应 HLSL 的 RWByteAddressBuffer / GLSL 的 writeonly SSBO。
                bgfx.bgfx_set_compute_indirect_buffer_cj(stage, toBgfx(handle), bgfx.Access.Write.value())
        })
    }
}
