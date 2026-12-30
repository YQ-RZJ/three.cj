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
 * @file[zh-cn] WebWasm OpenAL 的 wasm32-wasi 后端（宿主 WebAudio 桥）
 * @brief[zh-cn] 用宿主 JS（three.cj-cxx/webaudio/webaudio.js）替代 openal-soft
 * @explain[zh-cn]
 *   wasm32-wasi 下无法编译/链接 openal-soft，音频输出改由宿主 WebAudio 提供。
 *   本文件只实现引擎**实际用到**的 23 个 `al*_cj` 包装（用
 *   `@When[os == "WASI"]` 与原生实现互斥），`three.audio.*` 调用方零改动。
 *
 *   映射：AL buffer → AudioBuffer（PCM 直传）；AL source →
 *   BufferSourceNode + PannerNode + GainNode；AL listener → AudioListener。
 *
 * @attention[wasm] 能力丢失（相对 openal-soft）：
 *   - 浏览器要求首次音频在用户手势后启动，宿主会自动 `resume()`；
 *   - `alGetSourcef` / `alGetSourcei` 返回的是桥自己维护的状态，不是硬件状态；
 *   - 多普勒（dopplerFactor / dopplerVelocity / speedOfSound）与距离模型
 *     只做参数记录，WebAudio 不暴露对应全局开关。
 *
 * @file[en] WebWasm  OpenAL backend for wasm32-wasi backed by host WebAudio
 */

protected package three._vendor.openalsoft4cj.al

import std.core.*

// =============================================================================
// 桥接层：宿主 JS 契约（ABI 与 three.cj-cxx/webaudio/webaudio.js 对齐）
// =============================================================================

/** @brief[zh-cn] 生成对象：kind 1=source 2=buffer 3=effect 4=filter 5=slot */
@When[os == "WASI"]
foreign func three_web_al_gen(kind: Int32, n: Int32, out: CPointer<UInt32>): Int32

/** @brief[zh-cn] 删除对象（kind 同上） */
@When[os == "WASI"]
foreign func three_web_al_delete(kind: Int32, n: Int32, ids: CPointer<UInt32>): Int32

/** @brief[zh-cn] 上传 PCM 数据（format 为 AL_FORMAT_*） */
@When[os == "WASI"]
foreign func three_web_al_buffer_data(buffer: Int32, format: Int32, data: CPointer<UInt8>,
                                      size: Int32, samplerate: Int32): Int32

/** @brief[zh-cn] 源标量属性 */
@When[os == "WASI"]
foreign func three_web_al_source_f(source: Int32, param: Int32, value: Float64): Int32

/** @brief[zh-cn] 源向量属性（POSITION / VELOCITY / DIRECTION） */
@When[os == "WASI"]
foreign func three_web_al_source_3f(source: Int32, param: Int32, x: Float64, y: Float64,
                                    z: Float64): Int32

/** @brief[zh-cn] 源整型属性（LOOPING / SOURCE_RELATIVE / BUFFER） */
@When[os == "WASI"]
foreign func three_web_al_source_i(source: Int32, param: Int32, value: Int32): Int32

/** @brief[zh-cn] 源三元整型属性（EFX 槽绑定等，wasm 下未实现） */
@When[os == "WASI"]
foreign func three_web_al_source_3i(source: Int32, param: Int32, a: Int32, b: Int32,
                                    c: Int32): Int32

/** @brief[zh-cn] 播放控制：1=play 2=stop 3=pause 4=rewind */
@When[os == "WASI"]
foreign func three_web_al_source_cmd(source: Int32, cmd: Int32): Int32

/** @brief[zh-cn] 缓冲队列：unqueue=0 入队，unqueue=1 取回已播完的 */
@When[os == "WASI"]
foreign func three_web_al_source_queue(source: Int32, n: Int32, bufs: CPointer<UInt32>,
                                       unqueue: Int32): Int32

/** @brief[zh-cn] 查询源浮点属性 */
@When[os == "WASI"]
foreign func three_web_al_source_get_f(source: Int32, param: Int32): Float64

/** @brief[zh-cn] 查询源整型属性（SOURCE_STATE / BUFFERS_*） */
@When[os == "WASI"]
foreign func three_web_al_source_get_i(source: Int32, param: Int32): Int32

/** @brief[zh-cn] 监听器标量属性（GAIN） */
@When[os == "WASI"]
foreign func three_web_al_listener_f(param: Int32, value: Float64): Int32

/** @brief[zh-cn] 监听器位置/速度 */
@When[os == "WASI"]
foreign func three_web_al_listener_3f(param: Int32, x: Float64, y: Float64, z: Float64): Int32

/** @brief[zh-cn] 监听器朝向（forward + up 共 6 个分量） */
@When[os == "WASI"]
foreign func three_web_al_listener_6f(param: Int32, fx: Float64, fy: Float64, fz: Float64,
                                      ux: Float64, uy: Float64, uz: Float64): Int32

/** @brief[zh-cn] 全局参数：1=dopplerFactor 2=dopplerVelocity 3=speedOfSound 4=distanceModel */
@When[os == "WASI"]
foreign func three_web_al_global(cmd: Int32, value: Float64): Int32

// =============================================================================
// 引擎实际使用的 al* 包装（wasm 实现）
// =============================================================================

/**
 * @brief[zh-cn] 多普勒因子
 * @attention[wasm] 仅记录参数，WebAudio 不暴露该全局开关
 */
@When[os == "WASI"]
public func alDopplerFactor_cj(value: Float32): Unit {
    unsafe { three_web_al_global(1, Float64(value)) }
}

/** @attention[wasm] 同 alDopplerFactor_cj */
@When[os == "WASI"]
public func alDopplerVelocity_cj(value: Float32): Unit {
    unsafe { three_web_al_global(2, Float64(value)) }
}

/** @attention[wasm] 距离模型仅记录参数 */
@When[os == "WASI"]
public func alDistanceModel_cj(distanceModel: UInt32): Unit {
    unsafe { three_web_al_global(4, Float64(distanceModel)) }
}

/** @attention[wasm] 声速仅记录参数 */
@When[os == "WASI"]
public func alSpeedOfSound_cj(value: Float32): Unit {
    unsafe { three_web_al_global(3, Float64(value)) }
}

/** @brief[zh-cn] 监听器标量属性（GAIN） */
@When[os == "WASI"]
public func alListenerf_cj(param: UInt32, value: Float32): Unit {
    unsafe { three_web_al_listener_f(Int32(param), Float64(value)) }
}

/** @brief[zh-cn] 监听器向量属性（ORIENTATION 为 6 个分量，其余 3 个） */
@When[os == "WASI"]
public func alListenerfv_cj(param: UInt32, values: CPointer<Float32>): Unit {
    if (values.isNull()) {
        return
    }
    if (param == AL_ORIENTATION) {
        unsafe {
            three_web_al_listener_6f(Int32(param), Float64(values.read()),
                Float64((values + 1).read()), Float64((values + 2).read()),
                Float64((values + 3).read()), Float64((values + 4).read()),
                Float64((values + 5).read()))
        }
    } else {
        unsafe {
            three_web_al_listener_3f(Int32(param), Float64(values.read()),
                Float64((values + 1).read()), Float64((values + 2).read()))
        }
    }
}

/** @brief[zh-cn] 生成音源 */
@When[os == "WASI"]
public func alGenSources_cj(n: Int32, sources: CPointer<UInt32>): Unit {
    unsafe { three_web_al_gen(1, n, sources) }
}

/** @brief[zh-cn] 删除音源 */
@When[os == "WASI"]
public func alDeleteSources_cj(n: Int32, sources: CPointer<UInt32>): Unit {
    unsafe { three_web_al_delete(1, n, sources) }
}

/** @brief[zh-cn] 音源标量属性（GAIN / PITCH / 距离参数等） */
@When[os == "WASI"]
public func alSourcef_cj(source: UInt32, param: UInt32, value: Float32): Unit {
    unsafe { three_web_al_source_f(Int32(source), Int32(param), Float64(value)) }
}

/** @brief[zh-cn] 音源向量属性（POSITION / VELOCITY / DIRECTION） */
@When[os == "WASI"]
public func alSourcefv_cj(source: UInt32, param: UInt32, values: CPointer<Float32>): Unit {
    if (values.isNull()) {
        return
    }
    unsafe {
        three_web_al_source_3f(Int32(source), Int32(param), Float64(values.read()),
            Float64((values + 1).read()), Float64((values + 2).read()))
    }
}

/** @brief[zh-cn] 音源整型属性（LOOPING / SOURCE_RELATIVE / BUFFER） */
@When[os == "WASI"]
public func alSourcei_cj(source: UInt32, param: UInt32, value: Int32): Unit {
    unsafe { three_web_al_source_i(Int32(source), Int32(param), value) }
}

/** @attention[wasm] EFX 槽绑定未实现（宿主返回失败，不抛错） */
@When[os == "WASI"]
public func alSource3i_cj(source: UInt32, param: UInt32, value1: Int32, value2: Int32,
                         value3: Int32): Unit {
    unsafe { three_web_al_source_3i(Int32(source), Int32(param), value1, value2, value3) }
}

/** @brief[zh-cn] 查询音源浮点属性 */
@When[os == "WASI"]
public func alGetSourcef_cj(source: UInt32, param: UInt32, value: CPointer<Float32>): Unit {
    if (value.isNull()) {
        return
    }
    let v = unsafe { three_web_al_source_get_f(Int32(source), Int32(param)) }
    unsafe { value.write(Float32(v)) }
}

/** @brief[zh-cn] 查询音源整型属性（SOURCE_STATE / BUFFERS_PROCESSED 等） */
@When[os == "WASI"]
public func alGetSourcei_cj(source: UInt32, param: UInt32, value: CPointer<Int32>): Unit {
    if (value.isNull()) {
        return
    }
    let v = unsafe { three_web_al_source_get_i(Int32(source), Int32(param)) }
    unsafe { value.write(v) }
}

/** @brief[zh-cn] 播放 */
@When[os == "WASI"]
public func alSourcePlay_cj(source: UInt32): Unit {
    unsafe { three_web_al_source_cmd(Int32(source), 1) }
}

/** @brief[zh-cn] 停止 */
@When[os == "WASI"]
public func alSourceStop_cj(source: UInt32): Unit {
    unsafe { three_web_al_source_cmd(Int32(source), 2) }
}

/** @brief[zh-cn] 暂停 */
@When[os == "WASI"]
public func alSourcePause_cj(source: UInt32): Unit {
    unsafe { three_web_al_source_cmd(Int32(source), 3) }
}

/** @brief[zh-cn] 入队缓冲（流式播放） */
@When[os == "WASI"]
public func alSourceQueueBuffers_cj(source: UInt32, nb: Int32, buffers: CPointer<UInt32>): Unit {
    unsafe { three_web_al_source_queue(Int32(source), nb, buffers, 0) }
}

/**
 * @brief[zh-cn] 取回已播放完的缓冲
 * @attention[wasm] 以宿主 onended 计数为准，取回的是"最近一次入队"的缓冲 id
 */
@When[os == "WASI"]
public func alSourceUnqueueBuffers_cj(source: UInt32, nb: Int32, buffers: CPointer<UInt32>): Unit {
    unsafe { three_web_al_source_queue(Int32(source), nb, buffers, 1) }
}

/** @brief[zh-cn] 生成缓冲 */
@When[os == "WASI"]
public func alGenBuffers_cj(n: Int32, buffers: CPointer<UInt32>): Unit {
    unsafe { three_web_al_gen(2, n, buffers) }
}

/** @brief[zh-cn] 删除缓冲 */
@When[os == "WASI"]
public func alDeleteBuffers_cj(n: Int32, buffers: CPointer<UInt32>): Unit {
    unsafe { three_web_al_delete(2, n, buffers) }
}

/** @brief[zh-cn] 上传 PCM 数据（AL_FORMAT_* + 采样率） */
@When[os == "WASI"]
public func alBufferData_cj(buffer: UInt32, format: UInt32, data: CPointer<Unit>, size: Int32,
                            samplerate: Int32): Unit {
    unsafe {
        three_web_al_buffer_data(Int32(buffer), Int32(format), CPointer<UInt8>(data), size,
            samplerate)
    }
}
