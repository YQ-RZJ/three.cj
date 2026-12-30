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
 * @file[zh-cn] RendererInitOptions 渲染器启动配置
 * @brief[zh-cn] 收拢引擎渲染器初始化阶段的全部启动参数
 * @explain[zh-cn] 统一定义渲染器启动参数（呈现/交换链/调试剖析），供
 * ThreeRenderer.initialize、IRenderBackend.initialize 与声明式窗口 renderWith 透传。
 * 后续新增启动参数统一在此追加字段，无需改动各层函数签名。默认值与重构前
 * initialize 的默认参数完全一致，保证既有调用行为不变。
 * 本文件位于零依赖的 _gfx 词汇包（经 three.renderers.common 公开重导出），
 * 以避免 _interfaces 与 common 之间的包级循环依赖。
 *
 * @file[en] RendererInitOptions renderer startup configuration
 * @brief[en] Collects all engine renderer initialization startup parameters
 * @explain[en] Defines renderer startup options (presentation / swap chain /
 * debug & profiling) in one place, passed through ThreeRenderer.initialize,
 * IRenderBackend.initialize and declarative Window.renderWith. Future startup
 * parameters are added as fields here without changing layer signatures. Defaults
 * match the pre-refactor initialize defaults exactly, keeping existing callers
 * behavior unchanged.
 * This file lives in the zero-dependency _gfx vocabulary package (publicly
 * re-exported via three.renderers.common) to avoid a package-level dependency
 * cycle between _interfaces and common.
 *
 * @package three
 */
protected package three.renderers._gfx

/**
 * @brief[zh-cn] 渲染器启动配置
 * @explain[zh-cn] 值域与重构前 initialize/bgfx 初始化的默认值保持一致：
 * vsync=false、msaa=0、maxAnisotropy=0、numBackBuffers=2、maxFrameLatency=2、
 * debug=false、profile=false。
 *
 * @brief[en] Renderer startup configuration
 * @explain[en] Defaults match the pre-refactor initialize/bgfx initialization:
 * vsync=false, msaa=0, maxAnisotropy=0, numBackBuffers=2, maxFrameLatency=2,
 * debug=false, profile=false.
 */
public class RendererInitOptions {
    /**
     * @brief[zh-cn] 是否开启垂直同步
     *
     * @brief[en] Enable vertical sync
     */
    public var vsync: Bool
    /**
     * @brief[zh-cn] 多重采样档位，取 GfxResetFlag.MSAA_* 常量（0 表示关闭）
     *
     * @brief[en] Multisample level, using GfxResetFlag.MSAA_* constants (0 = off)
     */
    public var msaa: UInt32
    /**
     * @brief[zh-cn] 最大各向异性过滤（0 = 不启用）
     *
     * @brief[en] Maximum anisotropy filtering (0 = disabled)
     */
    public var maxAnisotropy: UInt32
    /**
     * @brief[zh-cn] 后备缓冲数量（1~MAX_BACK_BUFFERS）
     *
     * @brief[en] Number of back buffers (1..MAX_BACK_BUFFERS)
     */
    public var numBackBuffers: UInt8
    /**
     * @brief[zh-cn] 允许的最大帧排队数
     *
     * @brief[en] Maximum queued frames allowed
     */
    public var maxFrameLatency: UInt8
    /**
     * @brief[zh-cn] 是否启用后端调试模式（bgfx Init.debug）
     *
     * @brief[en] Enable backend debug mode (bgfx Init.debug)
     */
    public var debug: Bool
    /**
     * @brief[zh-cn] 是否启用后端性能剖析（bgfx Init.profile）
     *
     * @brief[en] Enable backend profiling (bgfx Init.profile)
     */
    public var profile: Bool

    /**
     * @brief[zh-cn] 构造渲染器启动配置
     * @explain[zh-cn] 全部参数为带默认值的命名参数，构造时可按需直接指定，
     * 未指定的参数保持与重构前一致的默认值。
     * @param[zh-cn] vsync 是否开启垂直同步（默认 false，即不锁定刷新率）
     * msaa 多重采样档位（默认 0，关闭）
     * maxAnisotropy 最大各向异性过滤（默认 0，不启用）
     * numBackBuffers 后备缓冲数量（默认 2）
     * maxFrameLatency 允许的最大帧排队数（默认 2）
     * debug 是否启用后端调试模式（默认 false）
     * profile 是否启用后端性能剖析（默认 false）
     *
     * @brief[en] Constructs the renderer startup configuration
     * @explain[en] All parameters are named with defaults, so callers can specify
     * only the fields they need; unspecified fields keep the pre-refactor defaults.
     * @param[en] vsync Enable vertical sync (default false, refresh rate not capped)
     * msaa Multisample level (default 0, off)
     * maxAnisotropy Maximum anisotropy filtering (default 0, disabled)
     * numBackBuffers Number of back buffers (default 2)
     * maxFrameLatency Maximum queued frames allowed (default 2)
     * debug Enable backend debug mode (default false)
     * profile Enable backend profiling (default false)
     */
    public init(
        vsync!: Bool = false,
        msaa!: UInt32 = GfxResetFlag.NONE,
        maxAnisotropy!: UInt32 = GfxResetFlag.NONE,
        numBackBuffers!: UInt8 = 2u8,
        maxFrameLatency!: UInt8 = 2u8,
        debug!: Bool = false,
        profile!: Bool = false
    ) {
        this.vsync = vsync
        this.msaa = msaa
        this.maxAnisotropy = maxAnisotropy
        this.numBackBuffers = numBackBuffers
        this.maxFrameLatency = maxFrameLatency
        this.debug = debug
        this.profile = profile
    }

    /**
     * @brief[zh-cn] 计算对应的后端重置/呈现标志位
     * @explain[zh-cn] 按位组合：msaa | (vsync ? VSYNC : 0) | (maxAnisotropy != 0 ? MAXANISOTROPY : 0)，
     * 供初始化与 setSize 触发的后端 reset 复用，保证前后呈现设置一致。
     * @return[zh-cn] GfxResetFlag 组合后的标志位
     *
     * @brief[en] Computes the corresponding backend reset/presentation flags
     * @explain[en] Bitwise combination: msaa | (vsync ? VSYNC : 0) |
     * (maxAnisotropy != 0 ? MAXANISOTROPY : 0), reused by initialization and the
     * backend reset triggered by setSize so presentation settings stay consistent.
     * @return[en] Combined GfxResetFlag bits
     */
    public func toResetFlags(): UInt32 {
        var flags = this.msaa
        if (this.vsync) {
            flags |= GfxResetFlag.VSYNC
        }
        if (this.maxAnisotropy != GfxResetFlag.NONE) {
            flags |= GfxResetFlag.MAXANISOTROPY
        }
        return flags
    }
}
