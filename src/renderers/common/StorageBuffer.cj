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
 * @file[zh-cn] 存储缓冲
 * @brief[zh-cn] 存储缓冲类，用于 GPU 计算/存储的缓冲资源
 * @explain[zh-cn] StorageBuffer 表示可在计算着色器中读写的缓冲存储资源：持有
 * CPU 侧字节数据、字节大小、只读标记与待更新标记，并在首次参与 compute 时由
 * Renderer 向渲染后端申请 GPU 句柄（缓存于 internal 字段）。release() 幂等：
 * 释放后端句柄并清空本地缓存。
 *
 * @file[en] Storage Buffer
 * @brief[en] Storage buffer class, used for GPU compute/storage buffer resources
 * @explain[en] StorageBuffer represents a buffer storage resource readable/writable
 * in compute shaders: it holds the CPU-side bytes, byte size, read-only flag and
 * needs-update flag, and obtains a GPU handle from the render backend lazily on
 * first compute participation (cached in an internal field). release() is
 * idempotent: it releases the backend handle and clears the local cache.
 */
package three.renderers.common

import three.renderers._gfx.GfxVertexBufferHandle
import three.renderers._interfaces.IRenderBackend
import three.utils.safe.IReleasable

/**
 * @brief[zh-cn] 存储缓冲类
 * @explain[zh-cn] 用于 GPU 计算管线的缓冲存储资源。CPU 侧 data 为字节流（按
 * 着色器声明的结构解释，例如 16 字节对齐的 vec4 数组）；GPU 句柄由
 * Renderer.compute 在首次绑定时创建并缓存。
 *
 * @brief[en] Storage buffer class
 * @explain[en] Buffer storage resource for GPU compute pipelines. The CPU-side
 * data is a byte stream (interpreted per the shader's declared structure, e.g. a
 * 16-byte-aligned vec4 array); the GPU handle is created and cached by
 * Renderer.compute on first binding.
 */
public open class StorageBuffer <: IReleasable {
    /**
     * @brief[zh-cn] CPU 侧字节数据
     *
     * @brief[en] CPU-side byte data
     */
    public var data: Array<UInt8>

    /**
     * @brief[zh-cn] 字节大小
     *
     * @brief[en] Byte size
     */
    public var byteSize: Int64

    /**
     * @brief[zh-cn] 是否只读（只读缓冲以 COMPUTE_READ 创建，绑定访问为 Read）
     *
     * @brief[en] Whether read-only (read-only buffers are created with COMPUTE_READ and bound with Read access)
     */
    public var readOnly: Bool

    /**
     * @brief[zh-cn] 数据待更新标记（置位后下一次 compute 绑定时重建 GPU 缓冲）
     *
     * @brief[en] Data needs-update flag (when set, the GPU buffer is recreated on the next compute binding)
     */
    public var needsUpdate: Bool

    /**
     * @brief[zh-cn] 后端 GPU 句柄缓存（internal：仅引擎内部使用，最小可见性）
     *
     * @brief[en] Cached backend GPU handle (internal: engine-internal only, minimal visibility)
     */
    internal var _handle: GfxVertexBufferHandle = GfxVertexBufferHandle.INVALID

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
     * @brief[zh-cn] 构造存储缓冲
     * @param[zh-cn] data 初始字节数据
     * readOnly 是否只读，默认 false（可被计算着色器读写）
     *
     * @brief[en] Constructs a storage buffer
     * @param[en] data Initial byte data
     * readOnly Whether read-only, default false (readable/writable by compute shaders)
     */
    public init(data!: Array<UInt8> = [], readOnly!: Bool = false) {
        this.data = data
        this.byteSize = Int64(data.size)
        this.readOnly = readOnly
        this.needsUpdate = false
    }

    /**
     * @brief[zh-cn] 更新 CPU 侧数据并标记待上传
     * @param[zh-cn] bytes 新的字节数据
     *
     * @brief[en] Updates the CPU-side data and marks it for upload
     * @param[en] bytes New byte data
     */
    public func setData(bytes: Array<UInt8>): Unit {
        this.data = bytes
        this.byteSize = Int64(bytes.size)
        this.needsUpdate = true
    }

    /**
     * @brief[zh-cn] 标记数据待上传（数据内容被就地修改后调用）
     *
     * @brief[en] Marks the data for upload (call after modifying the data in place)
     */
    public func markNeedsUpdate(): Unit {
        this.needsUpdate = true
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
                backend.destroyStorageBuffer(this._handle, this.readOnly)
            }
        }
        this._handle = GfxVertexBufferHandle.INVALID
        this._backend = None
        this.data = Array<UInt8>()
        this.byteSize = 0
        this.needsUpdate = false
        return true
    }
}
