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
 * @file[zh-cn] renderers_preprocessing_scenecolorcapture 不透明场景颜色捕获
 * SceneColorCapture 的 Lua 绑定（three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.preprocessing.SceneColorCapture 绑定为 Lua 类型
 * @explain[zh-cn] 构造 new(renderer)：构造时把捕获闭包注入 ThreeRenderer 的场景颜色捕获钩子；
 * 框架在每主视主 pass 前复用当前 renderItems 绘制不透明项，产物按 sampler 名登记到后端。
 * 绑定 release() 与只读 releasable（实现 IReleasable），以及常量 SAMPLER_NAME / PARAMS_UNIFORM /
 * TEXTURE_STAGE（按 staticMethod 取值，与引擎其它常量绑定风格一致）。
 * 使用前提：构造与常量读取为纯数据操作；release() 会销毁捕获 RT，必须在引擎完成渲染后端初始化后调用。
 *
 * @file[en] renderers_preprocessing_scenecolorcapture  Lua binding of the opaque scene color
 * capture (three.script.prebind)
 * @brief[en] Binds three.renderers.preprocessing.SceneColorCapture as a Lua type
 * @explain[en] Constructor new(renderer): the capture closure is injected into ThreeRenderer's
 * scene-color capture hook on construction; the framework reuses the current renderItems to draw
 * opaque items before each main view's main pass, registering the output to the backend by sampler
 * name.
 * Binds release() and the read-only releasable (implements IReleasable), plus the constants
 * SAMPLER_NAME / PARAMS_UNIFORM / TEXTURE_STAGE (read as staticMethods, matching the other
 * engine constant bindings).
 * Precondition: construction and constant reads are pure data operations; release() destroys the
 * capture RTs and may only be called after the engine has finished render-backend initialization.
 */
package three.script.prebind

import three.renderers.preprocessing.*
import three.renderers.ThreeRenderer
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 安装 SceneColorCapture 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.preprocessing.SceneColorCapture）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of SceneColorCapture
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.preprocessing.SceneColorCapture)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installSceneColorCapture(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.preprocessing.SceneColorCapture")
    // ===== 构造（注入渲染器场景颜色捕获钩子） =====
    b.constructor {
        args => SceneColorCapture(prebindAs<ThreeRenderer>(args, 0))
    }
    // ===== IReleasable =====
    b.property("releasable", getter: Some({ref => LuaValue.of(ref.cast<SceneColorCapture>().releasable)}))
    b.method("release") {
        ref, _ => [LuaValue.of(ref.cast<SceneColorCapture>().release())]
    }
    // ===== 常量（按函数取值） =====
    b.staticMethod("SAMPLER_NAME") {_ => [LuaValue.of(SceneColorCapture.SAMPLER_NAME)]}
    b.staticMethod("PARAMS_UNIFORM") {_ => [LuaValue.of(SceneColorCapture.PARAMS_UNIFORM)]}
    b.staticMethod("TEXTURE_STAGE") {_ => [LuaValue.of(Int64(SceneColorCapture.TEXTURE_STAGE))]}
    b.install(vm)
}
