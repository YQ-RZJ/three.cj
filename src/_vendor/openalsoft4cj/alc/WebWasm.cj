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
 * @file[zh-cn] WebWasm ALC（音频设备/上下文）的 wasm32-wasi 后端
 * @brief[zh-cn] 用宿主 WebAudio 替代 openal-soft 的设备与上下文管理
 * @explain[zh-cn] 设备/上下文在 wasm 下退化为"单个 AudioContext"：
 *   - `alcOpenDevice` → 探测宿主是否有 WebAudio（无则返回 null，与 OpenAL 一致）；
 *   - `alcCreateContext` / `alcMakeContextCurrent` → 直接成功；
 *   - `alcGetIntegerv` 返回固定的输出参数（44.1kHz / 60Hz 刷新 / 255 个源上限）。
 *
 * @attention[wasm] 采集（`alcCapture*`）未实现：`alcCaptureOpenDevice` 恒返回 null，
 *   其余采集函数为空操作；`alcGetStringiSOFT` 恒返回 null。
 *
 * @file[en] WebWasm  ALC (device/context) backend for wasm32-wasi
 */

protected package three._vendor.openalsoft4cj.alc

import std.core.*

// =============================================================================
// 桥接层：宿主 JS 契约（ABI 与 three.cj-cxx/webaudio/webaudio.js 对齐）
// =============================================================================

/**
 * @brief[zh-cn] ALC 命令：1=openDevice 2=closeDevice 3=createContext 4=makeCurrent
 * 5=destroyContext 6=getError 8=captureOpen 9=captureStart/Stop
 */
@When[os == "WASI"]
foreign func three_web_alc_cmd(op: Int32, handle: Int64, a: Int32, s: CString): Int64

// =============================================================================
// 内部工具
// =============================================================================

/** @brief[zh-cn] 用整型值构造非空句柄 */
private func _newHandle(v: Int64): CPointer<Unit> {
    let p = unsafe { LibC.malloc<Int64>() }
    unsafe { p.write(v) }
    return unsafe { CPointer<Unit>(p) }
}

/** @brief[zh-cn] 从句柄读回整型值（空句柄返回 0） */
private func _handleValue(h: CPointer<Unit>): Int64 {
    if (h.isNull()) {
        return 0
    }
    return unsafe { CPointer<Int64>(h).read() }
}

private func _rc01(rc: Int64): Int64 {
    if (rc != 0) {
        return 1
    }
    return 0
}

private func _empty(): CString {
    return unsafe { LibC.mallocCString("") }
}

// =============================================================================
// 引擎实际使用的 alc* 包装（wasm 实现）
// =============================================================================

/** @brief[zh-cn] 打开默认设备（无 WebAudio 时返回 null） */
@When[os == "WASI"]
public func alcOpenDevice_cj(devicename: CString): CPointer<Unit> {
    let id = unsafe { three_web_alc_cmd(1, 0, 0, devicename) }
    if (id <= 0) {
        return CPointer<Unit>()
    }
    return _newHandle(id)
}

@When[os == "WASI"]
public func alcCloseDevice_cj(device: CPointer<Unit>): UInt8 {
    let rc = unsafe { three_web_alc_cmd(2, _handleValue(device), 0, _empty()) }
    if (!device.isNull()) {
        unsafe { LibC.free(CPointer<Int64>(device)) }
    }
    return UInt8(_rc01(rc))
}

/** @brief[zh-cn] 创建上下文（wasm 下固定单上下文） */
@When[os == "WASI"]
public func alcCreateContext_cj(device: CPointer<Unit>,
                                attrlist: CPointer<Int32>): CPointer<Unit> {
    let id = unsafe { three_web_alc_cmd(3, _handleValue(device), 0, _empty()) }
    if (id <= 0) {
        return CPointer<Unit>()
    }
    return _newHandle(id)
}

@When[os == "WASI"]
public func alcMakeContextCurrent_cj(context: CPointer<Unit>): UInt8 {
    let rc = unsafe { three_web_alc_cmd(4, _handleValue(context), 0, _empty()) }
    return UInt8(_rc01(rc))
}

@When[os == "WASI"]
public func alcDestroyContext_cj(context: CPointer<Unit>): Unit {
    unsafe { three_web_alc_cmd(5, _handleValue(context), 0, _empty()) }
    if (!context.isNull()) {
        unsafe { LibC.free(CPointer<Int64>(context)) }
    }
}

@When[os == "WASI"]
public func alcGetError_cj(device: CPointer<Unit>): UInt32 {
    return UInt32(unsafe { three_web_alc_cmd(6, _handleValue(device), 0, _empty()) })
}

/**
 * @brief[zh-cn] 查询整型参数
 * @attention[wasm] 输出为固定值（44.1kHz / 60Hz / 255 源上限），与宿主实际能力无关
 */
@When[os == "WASI"]
public func alcGetIntegerv_cj(device: CPointer<Unit>, param: UInt32, size: Int32,
                              values: CPointer<Int32>): Unit {
    if (values.isNull()) {
        return
    }
    var v: Int32 = 0
    match (param) {
        case 0x1007 => v = 44100 // ALC_FREQUENCY
        case 0x1008 => v = 60 // ALC_REFRESH
        case 0x1009 => v = 0 // ALC_SYNC
        case 0x1010 => v = 255 // ALC_MONO_SOURCES
        case 0x1011 => v = 255 // ALC_STEREO_SOURCES
        case _ => v = 0
    }
    unsafe { values.write(v) }
}

/**
 * @brief[zh-cn] 打开采集设备
 * @attention[wasm] 恒返回 null：采集未实现
 */
@When[os == "WASI"]
public func alcCaptureOpenDevice_cj(devicename: CString, frequency: UInt32, format: UInt32,
                                    buffersize: Int32): CPointer<Unit> {
    return CPointer<Unit>()
}

@When[os == "WASI"]
public func alcCaptureCloseDevice_cj(device: CPointer<Unit>): UInt8 {
    return 1
}

@When[os == "WASI"]
public func alcCaptureStart_cj(device: CPointer<Unit>): Unit {
}

@When[os == "WASI"]
public func alcCaptureStop_cj(device: CPointer<Unit>): Unit {
}

/** @attention[wasm] 采集未实现：缓冲内容保持调用方传入的原值 */
@When[os == "WASI"]
public func alcCaptureSamples_cj(device: CPointer<Unit>, buffer: CPointer<Unit>,
                                 samples: Int32): Unit {
}

/** @attention[wasm] 恒返回空串（宿主不提供 ALC 扩展字符串） */
@When[os == "WASI"]
public func alcGetStringiSOFT_cj(device: CPointer<Unit>, paramName: UInt32,
                                 index: Int32): CString {
    return _empty()
}
