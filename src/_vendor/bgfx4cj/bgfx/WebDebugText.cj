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
 * @file[zh-cn] bgfx4cj Web 调试文本桥（wasm32-wasi 专用）
 * @brief[zh-cn] 承载宿主 DOM 覆盖层调试文本的 foreign 桥接声明与仓颉包装
 * @explain[zh-cn] WASI 下 bgfx 的 dbgText 在 WebGL 桥下不出画面，改由宿主 DOM 覆盖层承载
 *                同样的 dbgTextClear / dbgTextPrintf 语义（文本位置/颜色约定不变）。
 *                本文件集中放置该桥接声明（foreign func 仅允许在 src/_vendor/），
 *                并对外提供 *_cj 包装供 BgfxBackend 的 WASI 分支调用。
 *
 * @file[en] bgfx4cj Web debug-text bridge (wasm32-wasi only)
 * @brief[en] Holds the foreign bridge declarations and Cangjie wrappers for the host DOM debug-text overlay
 * @explain[en] Under WebGL on WASI, bgfx dbgText draws nothing; the host DOM overlay takes over
 *                the same dbgTextClear / dbgTextPrintf semantics (text position/color conventions unchanged).
 *                This file keeps the bridge declarations (foreign func is only allowed under
 *                src/_vendor/) and exposes *_cj wrappers for BgfxBackend's WASI branches.
 *
 * @package three._vendor.bgfx4cj.bgfx
 */
protected package three._vendor.bgfx4cj.bgfx

/**
 * @brief[zh-cn] 清空宿主调试文本覆盖层
 *
 * @brief[en] Clears the host debug-text overlay
 */
@When[os == "WASI"]
foreign func three_host_debug_text_clear(): Unit

/**
 * @brief[zh-cn] 在宿主调试文本覆盖层打印（x/y 为字符格坐标，attr 为 bgfx 颜色属性）
 * @param[zh-cn] x 列（字符格）
 * @param[zh-cn] y 行（字符格）
 * @param[zh-cn] attr bgfx 文本颜色属性
 * @param[zh-cn] text 文本（C 字符串）
 *
 * @brief[en] Prints to the host debug-text overlay (x/y are character cells, attr is the bgfx color attribute)
 * @param[en] x Column in character cells
 * @param[en] y Row in character cells
 * @param[en] attr bgfx text color attribute
 * @param[en] text Text (C string)
 */
@When[os == "WASI"]
foreign func three_host_debug_text_printf(x: UInt16, y: UInt16, attr: UInt8, text: CString): Unit

/**
 * @brief[zh-cn] 清空宿主调试文本覆盖层（调用 foreign 桥）
 *
 * @brief[en] Clears the host debug-text overlay (calls the foreign bridge)
 */
@When[os == "WASI"]
public func three_host_debug_text_clear_cj(): Unit {
    unsafe {
        three_host_debug_text_clear()
    }
}

/**
 * @brief[zh-cn] 在宿主调试文本覆盖层打印（调用 foreign 桥）
 * @param[zh-cn] x 列（字符格）
 * @param[zh-cn] y 行（字符格）
 * @param[zh-cn] attr bgfx 文本颜色属性
 * @param[zh-cn] text 文本（C 字符串）
 *
 * @brief[en] Prints to the host debug-text overlay (calls the foreign bridge)
 * @param[en] x Column in character cells
 * @param[en] y Row in character cells
 * @param[en] attr bgfx text color attribute
 * @param[en] text Text (C string)
 */
@When[os == "WASI"]
public func three_host_debug_text_printf_cj(x: UInt16, y: UInt16, attr: UInt8, text: CString): Unit {
    unsafe {
        three_host_debug_text_printf(x, y, attr, text)
    }
}
