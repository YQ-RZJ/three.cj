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
 * @file[zh-cn] imgui4cj Web 后端桥（wasm32-wasi 专用）
 * @brief[zh-cn] 承载 wasm 垫片 imgui_impl_web.cpp 的 foreign 桥接声明与仓颉包装
 * @explain[zh-cn] WASI 下没有 SDL3 窗口后端，ImGui 的平台后端符号由 wasm 垫片
 *                imgui_impl_web.cpp 提供；每帧的 dt / 逻辑宽高需经宿主桥
 *                three_imgui_web_begin_frame 传入。本文件集中放置该桥接声明
 *                （foreign func 仅允许在 src/_vendor/），并对外提供同签名的
 *                平台统一包装 imgui_web_begin_frame_cj（非 WASI 为空实现）。
 *
 * @file[en] imgui4cj Web backend bridge (wasm32-wasi only)
 * @brief[en] Holds the foreign bridge declaration and Cangjie wrapper for the wasm shim imgui_impl_web.cpp
 * @explain[en] WASI has no SDL3 window backend; ImGui platform backend symbols come from the wasm
 *                shim imgui_impl_web.cpp, and per-frame dt / logical size are passed through the host
 *                bridge three_imgui_web_begin_frame. This file keeps the bridge declaration (foreign
 *                func is only allowed under src/_vendor/) and exposes a platform-uniform wrapper
 *                imgui_web_begin_frame_cj (no-op on non-WASI).
 *
 * @package three._vendor.imgui4cj.imgui
 */
protected package three._vendor.imgui4cj.imgui

/**
 * @brief[zh-cn] 通知 wasm ImGui 垫片开始新帧（记录 dt / 逻辑宽高）
 * @param[zh-cn] dt 帧时间步长（秒）
 * @param[zh-cn] w 逻辑宽度（像素）
 * @param[zh-cn] h 逻辑高度（像素）
 *
 * @brief[en] Notifies the wasm ImGui shim of a new frame (records dt / logical size)
 * @param[en] dt Frame delta time in seconds
 * @param[en] w Logical width in pixels
 * @param[en] h Logical height in pixels
 */
@When[os == "WASI"]
foreign func three_imgui_web_begin_frame(dt: Float32, w: Float32, h: Float32): Unit

/**
 * @brief[zh-cn] 通知 wasm ImGui 垫片开始新帧（WASI 调 foreign 桥）
 * @param[zh-cn] dt 帧时间步长（秒）
 * @param[zh-cn] w 逻辑宽度（像素）
 * @param[zh-cn] h 逻辑高度（像素）
 *
 * @brief[en] Notifies the wasm ImGui shim of a new frame (WASI calls the foreign bridge)
 * @param[en] dt Frame delta time in seconds
 * @param[en] w Logical width in pixels
 * @param[en] h Logical height in pixels
 */
@When[os == "WASI"]
public func imgui_web_begin_frame_cj(dt: Float32, w: Float32, h: Float32): Unit {
    unsafe {
        three_imgui_web_begin_frame(dt, w, h)
    }
}

/**
 * @brief[zh-cn] 通知 wasm ImGui 垫片开始新帧（非 WASI 空实现：原生后端自行查询窗口）
 * @param[zh-cn] dt 帧时间步长（秒）
 * @param[zh-cn] w 逻辑宽度（像素）
 * @param[zh-cn] h 逻辑高度（像素）
 *
 * @brief[en] Notifies the wasm ImGui shim of a new frame (non-WASI no-op: native backend queries the window itself)
 * @param[en] dt Frame delta time in seconds
 * @param[en] w Logical width in pixels
 * @param[en] h Logical height in pixels
 */
@When[os != "WASI"]
public func imgui_web_begin_frame_cj(dt: Float32, w: Float32, h: Float32): Unit {}
