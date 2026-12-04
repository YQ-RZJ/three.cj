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
 * @file[zh-cn] renderers_preprocessing_preprocessingpipeline 预处理 pass 链调度器
 * PreProcessingPipeline 的 Lua 绑定（three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.preprocessing.PreProcessingPipeline 绑定为 Lua 类型
 * @explain[zh-cn] 构造 new(renderer)：构造时把调度闭包注入 ThreeRenderer 的预处理钩子，
 * 因此之后每帧 renderer.render 前，框架会逐主视执行已注册 pass 的 prepare。
 * 绑定 renderer（只读）/ passes（Lua 对象数组，赋值时整体替换）/ addPass(pass) /
 * allocViewId() / setSize(width, height) / release() 与只读 releasable（实现 IReleasable）。
 * 使用前提：构造会向渲染器注册钩子，属纯数据操作；setSize / release 会触达 GPU 资源，经
 * runOnRenderThread 投递到渲染线程执行，必须在引擎完成渲染后端初始化后调用。
 *
 * @file[en] renderers_preprocessing_preprocessingpipeline  Lua binding of the pre-processing pass
 * chain scheduler (three.script.prebind)
 * @brief[en] Binds three.renderers.preprocessing.PreProcessingPipeline as a Lua type
 * @explain[en] Constructor new(renderer): the dispatch closure is injected into ThreeRenderer's
 * pre-processing hook on construction, so the framework runs prepare for every registered pass per
 * main view before each renderer.render call.
 * Binds renderer (read-only) / passes (Lua object array, replaced wholesale on assignment) /
 * addPass(pass) / allocViewId() / setSize(width, height) / release() and the read-only releasable
 * (implements IReleasable).
 * Precondition: construction registers a hook on the renderer and is a pure data operation;
 * setSize / release touch GPU resources and are posted to the render thread via runOnRenderThread,
 * so they may only be called after the engine has finished render-backend initialization.
 */
package three.script.prebind

import three.renderers.preprocessing.*
import three.renderers.ThreeRenderer
import std.collection.*
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 将预 pass 链转为 Lua 对象数组
 * @param[zh-cn] list 预 pass 链
 * @return[zh-cn] Lua 值
 *
 * @brief[en] Converts a pre-pass chain into a Lua object array
 * @param[en] list The pre-pass chain
 * @return[en] The Lua value
 */
internal func _prebindPrePassArrayToLua(list: ArrayList<PreProcessingPass>): LuaValue {
    let n = list.size
    var out = Array<LuaValue>(n, {_ => LuaValue.Nil})
    for (i in 0..n) {
        out[i] = prebindRegister(list[i], "three.renderers.preprocessing.PreProcessingPass")
    }
    return LuaValue.Array(out)
}

/**
 * @brief[zh-cn] 将 Lua 数组转为预 pass 链（元素须为已注册 PreProcessingPass 对象）
 * @param[zh-cn] vm 目标虚拟机（Lua 表参数需经此读取）
 * @param[zh-cn] v 待转换的 Lua 值
 * @return[zh-cn] 预 pass 链
 *
 * @brief[en] Converts a Lua array into a pre-pass chain (elements must be registered
 * PreProcessingPass objects)
 * @param[en] vm The target virtual machine (needed to read Lua table arguments)
 * @param[en] v The Lua value to convert
 * @return[en] The pre-pass chain
 */
internal func _prebindPrePassArrayFromLua(vm: LuaVM, v: LuaValue): ArrayList<PreProcessingPass> {
    return prebindObjList<PreProcessingPass>(vm, [v], 0)
}

/**
 * @brief[zh-cn] 安装 PreProcessingPipeline 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.preprocessing.PreProcessingPipeline）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of PreProcessingPipeline
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.preprocessing.PreProcessingPipeline)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installPreProcessingPipeline(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.preprocessing.PreProcessingPipeline")
    // ===== 构造（注入渲染器预处理钩子） =====
    b.constructor {
        args => PreProcessingPipeline(prebindAs<ThreeRenderer>(args, 0))
    }
    // ===== 属性 =====
    b.property("renderer", getter: Some({
        ref => prebindRegister(ref.cast<PreProcessingPipeline>().renderer, "three.renderers.ThreeRenderer")
    }))
    b.property("passes", getter: Some({ref => _prebindPrePassArrayToLua(ref.cast<PreProcessingPipeline>().passes)}),
        setter: Some({
            ref, v => ref.cast<PreProcessingPipeline>().passes = _prebindPrePassArrayFromLua(vm, v)
        }))
    // ===== pass 链管理 =====
    b.method("addPass") {
        ref, args =>
            ref.cast<PreProcessingPipeline>().addPass(prebindAs<PreProcessingPass>(args, 0))
            Array<LuaValue>()
    }
    b.method("allocViewId") {
        ref, _ => [LuaValue.of(Int64(ref.cast<PreProcessingPipeline>().allocViewId()))]
    }
    b.method("setSize") {
        ref, args =>
            ref.cast<PreProcessingPipeline>().setSize(prebindInt(args, 0), prebindInt(args, 1))
            Array<LuaValue>()
    }
    // ===== IReleasable =====
    b.property("releasable", getter: Some({ref => LuaValue.of(ref.cast<PreProcessingPipeline>().releasable)}))
    b.method("release") {
        ref, _ => [LuaValue.of(ref.cast<PreProcessingPipeline>().release())]
    }
    b.install(vm)
}
