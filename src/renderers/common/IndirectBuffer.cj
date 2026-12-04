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
 * @file[zh-cn] GPU 间接绘制缓冲
 * @brief[zh-cn] 承载由计算着色器写入的 draw 参数的 GPU 缓冲，供间接绘制提交
 * @explain[zh-cn] 间接参数（indexCount / instanceCount / firstIndex / baseVertex /
 * firstInstance，或非索引布局的 vertexCount / instanceCount / firstVertex /
 * firstInstance）全部由 compute 着色器写入 GPU 缓冲，CPU 侧不填充内容；本类只负责
 * 申请/缓存后端句柄与释放。首次参与 Renderer.compute 时创建句柄（缓存在 internal
 * 字段），release() 幂等：销毁后端句柄并清空本地缓存。
 *
 * @file[en] GPU indirect draw buffer
 * @brief[en] GPU buffer carrying draw arguments written by a compute shader, used for
 * indirect draw submission
 * @explain[en] The indirect arguments (indexCount / instanceCount / firstIndex /
 * baseVertex / firstInstance, or the non-indexed layout vertexCount / instanceCount /
 * firstVertex / firstInstance) are entirely written into the GPU buffer by the compute
 * shader; the CPU never fills them. This class only creates/caches the backend handle and
 * releases it. The handle is created on first participation in Renderer.compute (cached in
 * an internal field); release() is idempotent: it destroys the backend handle and clears
 * the local cache.
 */
package three.renderers.common

import three.renderers._gfx.GfxIndirectBufferHandle
import three.renderers._interfaces.IRenderBackend
import three.utils.safe.IReleasable
public import three.renderers._interfaces.IIndirectBuffer

/**
 * @brief[zh-cn] GPU 间接绘制缓冲类
 * @explain[zh-cn] 使用示例：
 * ```
 * let indirect = IndirectBuffer(drawCount: 1)
 * geometry.setGpuIndirect(indirect)
 * renderer.compute(pipeline, bindings, 1, y: 1, z: 1, indirect: Some(indirect))
 * renderer.render(scene, camera)  // 绘制改用 submit_indirect，实例数由 GPU 写入
 * ```
 *
 * @brief[en] GPU indirect draw buffer class
 * @explain[en] Usage example:
 * ```
 * let indirect = IndirectBuffer(drawCount: 1)
 * geometry.setGpuIndirect(indirect)
 * renderer.compute(pipeline, bindings, 1, y: 1, z: 1, indirect: Some(indirect))
 * renderer.render(scene, camera)  // the draw uses submit_indirect; the instance count is GPU-written
 * ```
 */
public open class IndirectBuffer <: IReleasable & IIndirectBuffer {
    /**
     * @brief[zh-cn] 缓冲承载的 draw 参数条目数（≥1）
     *
     * @brief[en] Number of draw argument entries the buffer carries (>= 1)
     */
    private let _drawCount: Int64

    /**
     * @brief[zh-cn] 后端 GPU 句柄缓存（internal：仅引擎内部使用，最小可见性）
     *
     * @brief[en] Cached backend GPU handle (internal: engine-internal only, minimal visibility)
     */
    internal var _handle: GfxIndirectBufferHandle = GfxIndirectBufferHandle.INVALID

    /**
     * @brief[zh-cn] 创建该句柄的后端引用（release 时用于销毁句柄）
     *
     * @brief[en] Backend that created the handle (used to destroy it on release)
     */
    internal var _backend: ?IRenderBackend = None

    /**
     * @brief[zh-cn] 是否已释放（保证 release 幂等）
     *
     * @brief[en] Whether already released (makes release idempotent)
     */
    private var _released: Bool = false

    /**
     * @brief[zh-cn] 构造间接绘制缓冲
     * @param[zh-cn] drawCount 缓冲承载的 draw 参数条目数，默认 1（小于 1 时按 1 处理）
     *
     * @brief[en] Constructs an indirect draw buffer
     * @param[en] drawCount Number of draw argument entries, default 1 (clamped to 1 when less)
     */
    public init(drawCount!: Int64 = 1) {
        this._drawCount = if (drawCount < 1) {
            1
        } else {
            drawCount
        }
    }

    /**
     * @brief[zh-cn] 缓冲承载的 draw 参数条目数
     *
     * @brief[en] Number of draw argument entries the buffer carries
     */
    public prop drawCount: Int64 {
        get() {
            this._drawCount
        }
    }

    /**
     * @brief[zh-cn] 后端 GPU 句柄（未创建或已释放时为 INVALID）
     *
     * @brief[en] Backend GPU handle (INVALID before creation or after release)
     */
    public prop gpuHandle: GfxIndirectBufferHandle {
        get() {
            this._handle
        }
    }

    /**
     * @brief[zh-cn] 是否仍持有可释放资源
     * @return[zh-cn] 未释放返回 true
     *
     * @brief[en] Whether resources are still held
     * @return[en] true if not yet released
     */
    public prop releasable: Bool {
        get() {
            !this._released
        }
    }

    /**
     * @brief[zh-cn] 释放 GPU 句柄并清空本地缓存（幂等）
     * @return[zh-cn] 本次调用真正执行了释放返回 true；重复调用返回 false
     *
     * @brief[en] Releases the GPU handle and clears the local cache (idempotent)
     * @return[en] true if this call actually released; false on repeat calls
     */
    public func release(): Bool {
        if (this._released) {
            return false
        }
        this._released = true
        if (this._handle.isValid) {
            if (let Some(backend) <- this._backend) {
                backend.destroyIndirectBuffer(this._handle)
            }
        }
        this._handle = GfxIndirectBufferHandle.INVALID
        this._backend = None
        return true
    }
}
