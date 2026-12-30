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
 * @file[zh-cn] WebWasm EFX（混响/滤波/辅助槽）的 wasm32-wasi 后端
 * @brief[zh-cn] EFX 在 wasm 下不实现：对象生成/删除保持可用，参数设置全部忽略
 * @explain[zh-cn]
 *   WebAudio 没有与 EFX 一一对应的混响/滤波/辅助槽模型（需要自行拼
 *   ConvolverNode / BiquadFilterNode 并管理 IR 资源），第一版不实现。
 *   为了让 `three.audio.mixer.*` 的对象生命周期照常工作，这里仍按 OpenAL 语义
 *   分配/释放 id（交给宿主 webaudio.js 的 id 池），只是参数不生效。
 *
 * @attention[wasm] EFX 效果（reverb / chorus / distortion / echo / flanger /
 * vocal-morph / equalizer / compressor 等）、滤波器、辅助效果槽在 wasm 下
 * **全部为 no-op**：音频仍能播放，但没有这些音效。
 *
 * @file[en] WebWasm  EFX (effects/filters/auxiliary slots) backend for wasm32-wasi
 */

protected package three._vendor.openalsoft4cj.efx

import std.core.*

// =============================================================================
// 桥接层：宿主 JS 契约（ABI 与 three.cj-cxx/webaudio/webaudio.js 对齐）
// =============================================================================

/** @brief[zh-cn] 生成对象：kind 3=effect 4=filter 5=auxiliary slot */
@When[os == "WASI"]
foreign func three_web_al_gen(kind: Int32, n: Int32, out: CPointer<UInt32>): Int32

/** @brief[zh-cn] 删除对象（kind 同上） */
@When[os == "WASI"]
foreign func three_web_al_delete(kind: Int32, n: Int32, ids: CPointer<UInt32>): Int32

/** @brief[zh-cn] EFX 参数设置（wasm 下宿主直接返回 0，不产生任何效果） */
@When[os == "WASI"]
foreign func three_web_al_efx(cmd: Int32, id: Int32, param: Int32, iValue: Int32,
                              fValue: Float64): Int32

// =============================================================================
// 引擎实际使用的 efx 包装（wasm 实现）
// =============================================================================

/** @brief[zh-cn] 生成效果器（仅分配 id） */
@When[os == "WASI"]
public func alGenEffects_cj(n: Int32, effects: CPointer<UInt32>): Unit {
    unsafe { three_web_al_gen(3, n, effects) }
}

@When[os == "WASI"]
public func alDeleteEffects_cj(n: Int32, effects: CPointer<UInt32>): Unit {
    unsafe { three_web_al_delete(3, n, effects) }
}

/** @attention[wasm] 效果器整型参数不生效 */
@When[os == "WASI"]
public func alEffecti_cj(effect: UInt32, param: UInt32, iValue: Int32): Unit {
    unsafe { three_web_al_efx(1, Int32(effect), Int32(param), iValue, 0.0) }
}

/** @attention[wasm] 效果器浮点参数不生效 */
@When[os == "WASI"]
public func alEffectf_cj(effect: UInt32, param: UInt32, flValue: Float32): Unit {
    unsafe { three_web_al_efx(2, Int32(effect), Int32(param), 0, Float64(flValue)) }
}

/** @attention[wasm] 效果器向量参数不生效 */
@When[os == "WASI"]
public func alEffectfv_cj(effect: UInt32, param: UInt32, pflValues: CPointer<Float32>): Unit {
    var v = 0.0
    if (!pflValues.isNull()) {
        v = unsafe { Float64(pflValues.read()) }
    }
    unsafe { three_web_al_efx(3, Int32(effect), Int32(param), 0, v) }
}

/** @brief[zh-cn] 生成滤波器（仅分配 id） */
@When[os == "WASI"]
public func alGenFilters_cj(n: Int32, filters: CPointer<UInt32>): Unit {
    unsafe { three_web_al_gen(4, n, filters) }
}

@When[os == "WASI"]
public func alDeleteFilters_cj(n: Int32, filters: CPointer<UInt32>): Unit {
    unsafe { three_web_al_delete(4, n, filters) }
}

/** @attention[wasm] 滤波器整型参数不生效 */
@When[os == "WASI"]
public func alFilteri_cj(filter: UInt32, param: UInt32, iValue: Int32): Unit {
    unsafe { three_web_al_efx(4, Int32(filter), Int32(param), iValue, 0.0) }
}

/** @attention[wasm] 滤波器浮点参数不生效 */
@When[os == "WASI"]
public func alFilterf_cj(filter: UInt32, param: UInt32, flValue: Float32): Unit {
    unsafe { three_web_al_efx(5, Int32(filter), Int32(param), 0, Float64(flValue)) }
}

/** @brief[zh-cn] 生成辅助效果槽（仅分配 id） */
@When[os == "WASI"]
public func alGenAuxiliaryEffectSlots_cj(n: Int32, effectslots: CPointer<UInt32>): Unit {
    unsafe { three_web_al_gen(5, n, effectslots) }
}

@When[os == "WASI"]
public func alDeleteAuxiliaryEffectSlots_cj(n: Int32, effectslots: CPointer<UInt32>): Unit {
    unsafe { three_web_al_delete(5, n, effectslots) }
}

/** @attention[wasm] 辅助槽整型参数（如绑定效果器）不生效 */
@When[os == "WASI"]
public func alAuxiliaryEffectSloti_cj(effectslot: UInt32, param: UInt32, iValue: Int32): Unit {
    unsafe { three_web_al_efx(6, Int32(effectslot), Int32(param), iValue, 0.0) }
}

/** @attention[wasm] 辅助槽浮点参数不生效 */
@When[os == "WASI"]
public func alAuxiliaryEffectSlotf_cj(effectslot: UInt32, param: UInt32, flValue: Float32): Unit {
    unsafe { three_web_al_efx(7, Int32(effectslot), Int32(param), 0, Float64(flValue)) }
}
