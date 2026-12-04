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
 * @file[zh-cn] BgfxBackendGfxCompute 后端抽象接口实现（计算存储缓冲域）
 * @brief[zh-cn] BgfxBackend 对存储缓冲创建/更新/销毁/绑定/dispatch/回读与计算程序编译的实现
 * @explain[zh-cn] 存储缓冲按 bgfx compute 约定以"顶点缓冲"承载（与 bgfx 官方
 * compute 例程一致）：D3D11 后端为顶点缓冲创建的 UAV 格式为
 * R32G32B32A32_FLOAT（stride 16），因此计算着色器按 vec4/float4 数组访问，
 * 数据字节数须为 16 的整数倍。readOnly=true 用 COMPUTE_READ 创建，否则用
 * COMPUTE_READ_WRITE（同时具备 SRV/UAV，可读可写并可回读）。
 * 全部调用经 gfxBackendExec 路由到 bgfx 命令线程。
 *
 * @file[en] BgfxBackendGfxCompute backend abstraction interface implementation (compute storage buffer domain)
 * @brief[en] BgfxBackend's implementation of storage buffer create/update/destroy/bind/dispatch/readback and compute program compilation
 * @explain[en] Storage buffers are carried as vertex buffers per the bgfx compute
 * convention (the same as bgfx's official compute samples): the D3D11 backend
 * creates the UAV of a vertex buffer with format R32G32B32A32_FLOAT (stride 16),
 * so compute shaders access them as vec4/float4 arrays and the byte count must be
 * a multiple of 16. readOnly=true creates it with COMPUTE_READ, otherwise with
 * COMPUTE_READ_WRITE (both SRV and UAV, readable/writable/readback-capable).
 * Every call routes through gfxBackendExec onto the bgfx command thread.
 *
 * @package three.renderers._bgfx
 */
protected package three.renderers._bgfx
import std.collection.HashMap
import three._vendor.bgfx4cj.bgfx as bgfx
import three._vendor.bgfx4cj.bx.*
import three.renderers._gfx.*
import three.utils.log.*
import three.utils.log.macros.*
import three.utils.memory.AutoFreePtr
import three.utils.memory.PtrArray

// ============================================================================
// ===== 计算程序缓存（源码 + defines + profile → program） =====
// ============================================================================

/**
 * @brief[zh-cn] 计算程序缓存
 * @explain[zh-cn] 键 = 源码 + defines + profile（profile 为进程级编译期常量），
 * 命中即复用，避免每次 compute 重复走 shaderc 编译。缓存为包级单例（与
 * gfxLayoutPtrs 同款约定：bgfx 句柄空间是进程级的）；清理由 shutdown 在命令
 * 线程上执行。
 *
 * @brief[en] Compute program cache
 * @explain[en] Key = source + defines + profile (profile is a process-level compile-time
 * constant); a hit is reused, avoiding a shaderc recompile on every compute call.
 * The cache is a package-level singleton (the same convention as gfxLayoutPtrs: the
 * bgfx handle space is process-wide); cleanup runs on the command thread from shutdown.
 */
internal class GfxComputeProgramCache {
    private let programs = HashMap<String, GfxProgramHandle>()

    internal func get(key: String): Option<GfxProgramHandle> {
        this.programs.get(key)
    }

    internal func put(key: String, handle: GfxProgramHandle): Unit {
        this.programs.add(key, handle)
    }

    /** 销毁全部缓存程序（须在命令线程调用）。 */
    internal func clearAndDestroy(): Unit {
        for ((_, h) in this.programs) {
            if (h.isValid) {
                bgfx.bgfx_destroy_program_cj(toBgfx(h))
            }
        }
        this.programs.clear()
    }
}

internal let gfxComputePrograms = GfxComputeProgramCache()

// ============================================================================
// ===== 计算域实现 =====
// ============================================================================

extend BgfxBackend {
    /**
     * @brief[zh-cn] 在命令线程上创建一个存储缓冲（顶点缓冲承载，64 字节 stride 布局）
     * @param[zh-cn] data 初始字节数据
     * readOnly 是否只读
     * @return[zh-cn] 顶点缓冲句柄（失败为 INVALID）
     *
     * @brief[en] Creates a storage buffer on the command thread (carried as a vertex buffer, 64-byte-stride layout)
     * @param[en] data Initial byte data
     * readOnly Whether read-only
     * @return[en] Vertex buffer handle (INVALID on failure)
     */
    private func _createStorageBufferOnCmd(data: PtrArray<UInt8>, readOnly: Bool): GfxVertexBufferHandle {
        // 布局：4 个 4 分量 Float32 属性（Position/Normal/Tangent/TexCoord0）→ stride 64，
        // 每属性 16 字节 = 一个 vec4 槽。该 stride 会写入 VertexBuffer::m_stride，并被
        // bgfx_set_instance_data_from_vertex_buffer 取用为实例数据步进：D3D11 据此生成
        // 4 个 PER_INSTANCE 元素（TEXCOORD31..28），对应 VS 的 i_data0..i_data3。
        // 注意：D3D11 顶点缓冲的 UAV/SRV 始终按硬编码的 16 单元 stride
        // (R32G32B32A32_FLOAT) 创建，因此布局 stride 不影响 compute 着色器对数据的解释。
        let layoutHolder = AutoFreePtr<bgfx.VertexLayout>(unsafe { LibC.malloc<bgfx.VertexLayout>() })
        let layout = layoutHolder.get()
        bgfx.bgfx_vertex_layout_begin_cj(layout, bgfx.RendererType.Noop.value())
        bgfx.bgfx_vertex_layout_add_cj(layout, bgfx.Attrib.Position.value(), 4u8, bgfx.AttribType.Float.value(),
            false, false)
        bgfx.bgfx_vertex_layout_add_cj(layout, bgfx.Attrib.Normal.value(), 4u8, bgfx.AttribType.Float.value(),
            false, false)
        bgfx.bgfx_vertex_layout_add_cj(layout, bgfx.Attrib.Tangent.value(), 4u8, bgfx.AttribType.Float.value(),
            false, false)
        bgfx.bgfx_vertex_layout_add_cj(layout, bgfx.Attrib.TexCoord0.value(), 4u8, bgfx.AttribType.Float.value(),
            false, false)
        bgfx.bgfx_vertex_layout_end_cj(layout)
        let flags: UInt16 = if (readOnly) {
            GfxBufferFlag.COMPUTE_READ
        } else {
            GfxBufferFlag.COMPUTE_READ_WRITE
        }
        let layoutStride = bgfx.bgfx_vertex_layout_get_stride_cj(layout)
        let handle = bgfx.bgfx_create_vertex_buffer_cj(gfxCopyRef(data), layout, flags)
        layoutHolder.dispose()
        @LogDebug(["gpuStream", "createStorageBuffer handle.idx=${handle.idx} bytes=${data.size()} layoutStride=${layoutStride} flags=${flags} readOnly=${readOnly}"])
        return GfxVertexBufferHandle(handle.idx)
    }

    /** 创建存储缓冲（readOnly=true 用 COMPUTE_READ，否则 COMPUTE_READ_WRITE）。 */
    public func createStorageBuffer(data: PtrArray<UInt8>, readOnly: Bool): GfxVertexBufferHandle {
        // 后端已 shutdown 时不再触碰 bgfx（避免在关机后重启命令线程并调用原生 API）
        if (!this.initialized) {
            return GfxVertexBufferHandle.INVALID
        }
        let resultBox: Box<GfxVertexBufferHandle> = Box(GfxVertexBufferHandle.INVALID)
        gfxBackendExec.execSync({
            => resultBox.value = this._createStorageBufferOnCmd(data, readOnly)
        })
        return resultBox.value
    }

    /**
     * 更新存储缓冲内容：静态顶点缓冲不支持原地更新，销毁后按新数据重建并返回新句柄。
     */
    public func updateStorageBuffer(handle: GfxVertexBufferHandle, data: PtrArray<UInt8>,
        readOnly: Bool): GfxVertexBufferHandle {
        if (!this.initialized) {
            return GfxVertexBufferHandle.INVALID
        }
        let resultBox: Box<GfxVertexBufferHandle> = Box(GfxVertexBufferHandle.INVALID)
        gfxBackendExec.execSync({
            =>
                if (handle.isValid) {
                    bgfx.bgfx_destroy_vertex_buffer_cj(toBgfx(handle))
                }
                resultBox.value = this._createStorageBufferOnCmd(data, readOnly)
        })
        return resultBox.value
    }

    /** 销毁存储缓冲。 */
    public func destroyStorageBuffer(handle: GfxVertexBufferHandle, readOnly: Bool): Unit {
        if (!this.initialized) {
            return
        }
        gfxBackendExec.execSync({
            =>
                if (handle.isValid) {
                    bgfx.bgfx_destroy_vertex_buffer_cj(toBgfx(handle))
                }
        })
    }

    /** 绑定存储缓冲到计算槽位（access 取值与 GfxAccess.value() 一致：0=Read、1=Write、2=ReadWrite）。 */
    public func setComputeStorageBuffer(stage: UInt8, handle: GfxVertexBufferHandle, access: UInt8,
        readOnly: Bool): Unit {
        if (!this.initialized) {
            return
        }
        gfxBackendExec.execSync({
            =>
                let bgfxAccess = match (access) {
                    case 0 => bgfx.Access.Read
                    case 1 => bgfx.Access.Write
                    case _ => bgfx.Access.ReadWrite
                }
                bgfx.bgfx_set_compute_vertex_buffer_cj(stage, toBgfx(handle), bgfxAccess.value())
        })
    }

    /** 提交计算调度（关联主视图 0；view 0 在下一帧被提交时执行）。 */
    public func dispatchCompute(program: GfxProgramHandle, x: UInt32, y: UInt32, z: UInt32): Unit {
        if (!this.initialized) {
            return
        }
        gfxBackendExec.execSync({
            =>
                // 调度后必须丢弃计算绑定：否则 UAV 绑定会残留在编码器状态里，
                // 被随后的 draw submit 一并捕获，使同一缓冲在 D3D11 中同时作为
                // UAV 与实例顶点流绑定而被运行时丢弃（表现为实例数据全为 0）。
                bgfx.bgfx_dispatch_cj(0u16, toBgfx(program), x, y, z, bgfx.DISCARD_BINDINGS)
        })
    }

    /**
     * 回读存储缓冲到 CPU。任意缓冲回读须等 bgfx 的回读命令在后续帧执行完成，
     * 故实现内推进渲染帧（bgfx_frame）直至达到 bgfx_read_buffer 返回的就绪帧号；
     * 方法返回时 out 已可安全读取。返回就绪帧号（0 表示失败）。
     */
    public func readStorageBuffer(handle: GfxVertexBufferHandle, readOnly: Bool, out: PtrArray<UInt8>): UInt32 {
        if (!this.initialized) {
            return 0u32
        }
        let resultBox: Box<UInt32> = Box(0u32)
        let outRef = out
        gfxBackendExec.execSync(
            {
                =>
                    if (!handle.isValid || outRef.size() <= 0) {
                        resultBox.value = 0u32
                    } else {
                        // BufferRegion 需要带类型的 BufferHandle：存储缓冲以顶点缓冲承载
                        let vbh = toBgfx(handle)
                        let bufferHandle = bgfx.BufferHandle(vbh.idx,
                            UInt16(bgfx.BufferHandleType.VertexBuffer.value()))
                        let regionHolder = AutoFreePtr<bgfx.BufferRegion>(
                            unsafe { LibC.malloc<bgfx.BufferRegion>() })
                        let region = regionHolder.get()
                        unsafe { region.write(bgfx.BufferRegion()) }
                        bgfx.bgfx_buffer_region_init_buffer_cj(region, bufferHandle, 0u32, UInt32(outRef.size()))
                        let frame = bgfx.bgfx_read_buffer_cj(region, unsafe { CPointer<Unit>(outRef.data()) })
                        regionHolder.dispose()
                        if (frame != 0u32) {
                            // bgfx_read_buffer 返回 m_submit->frameNum + 2：推进帧直到数据就绪
                            var cur = bgfx.bgfx_frame_cj()
                            var guard: Int64 = 0
                            while (cur < frame && guard < 8) {
                                cur = bgfx.bgfx_frame_cj()
                                guard += 1
                            }
                        }
                        resultBox.value = frame
                    }
            }
        )
        return resultBox.value
    }

    /**
     * 由源码编译并缓存计算程序（键 = 源码 + defines + profile）。
     * 编译失败返回 INVALID，不抛异常。
     */
    public func createComputeProgramFromSource(source: String, defines: Array<String>): GfxProgramHandle {
        if (!this.initialized) {
            return GfxProgramHandle.INVALID
        }
        let key = _computeProgramKey(source, defines)
        let resultBox: Box<GfxProgramHandle> = Box(GfxProgramHandle.INVALID)
        gfxBackendExec.execSync(
            {
                =>
                    // 缓存的读写都在命令线程上进行（HashMap 非线程安全）
                    if (let Some(cached) <- gfxComputePrograms.get(key)) {
                        resultBox.value = cached
                    } else if (let Some(shader) <- ShaderLibs.compileCompute(source, defines: defines)) {
                        let program = GfxProgramHandle(
                            bgfx.bgfx_create_compute_program_cj(toBgfx(shader), true).idx)
                        if (program.isValid) {
                            gfxComputePrograms.put(key, program)
                        }
                        resultBox.value = program
                    }
            }
        )
        return resultBox.value
    }
}

/**
 * @brief[zh-cn] 计算程序缓存键（源码 + defines + profile）
 *
 * @brief[en] Compute program cache key (source + defines + profile)
 */
internal func _computeProgramKey(source: String, defines: Array<String>): String {
    var key = SHADER_PROFILE + "\u{1}" + source
    for (d in defines) {
        key += "\u{1}" + d
    }
    return key
}
