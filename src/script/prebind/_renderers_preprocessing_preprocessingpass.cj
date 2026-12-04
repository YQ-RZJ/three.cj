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
 * @file[zh-cn] renderers_preprocessing_preprocessingpass 预处理 pass 基类
 * PreProcessingPass 的 Lua 绑定（three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.preprocessing.PreProcessingPass 绑定为 Lua 类型并导出子类共用的
 * 成员安装函数
 * @explain[zh-cn] 绑定 enabled / passName（只读）、viewId() / assignViewId(id) / onAttach(pipeline) /
 * prepare(renderer, scene, camera, viewId, width, height) / setSize(width, height) / release() 与
 * 只读 releasable（PreProcessingPass 实现 IReleasable）。
 * 导出 _prebindPrePassMembers 供全部预 pass 子类复用（Lua 类表没有继承，子类必须在 b.install
 * 之前调用它）。所有回调按 PreProcessingPass 强转，经虚函数分派到子类实现。
 * 使用前提：prepare / setSize / release 会触达渲染后端 GPU 资源，必须由引擎完成渲染后端初始化
 * 且处于渲染线程（框架调度 prepare 时已满足）；构造与属性读写可安全调用。
 * 跳过成员及原因：无（本类无其它 public 成员）。
 *
 * @file[en] renderers_preprocessing_preprocessingpass  Lua binding of the pre-processing pass
 * base class (three.script.prebind)
 * @brief[en] Binds three.renderers.preprocessing.PreProcessingPass and exports the shared subclass
 * installer
 * @explain[en] Binds enabled / passName (read-only), viewId() / assignViewId(id) /
 * onAttach(pipeline) / prepare(renderer, scene, camera, viewId, width, height) /
 * setSize(width, height) / release() and the read-only releasable (PreProcessingPass implements
 * IReleasable).
 * _prebindPrePassMembers is exported for every pre-pass subclass (Lua class tables have no
 * inheritance, so subclasses must call it before b.install). All callbacks cast to
 * PreProcessingPass and rely on virtual dispatch.
 * Precondition: prepare / setSize / release touch render-backend GPU resources and may only be
 * called after the engine has finished render-backend initialization and on the render thread
 * (the framework already satisfies this when dispatching prepare); construction and property
 * access are safe at any time.
 * Skipped members and reasons: none (the class declares no other public members).
 */
package three.script.prebind

import three.renderers.preprocessing.*
import three.renderers.ThreeRenderer
import three.scene.scenegraph.Scene
import three.renderers.cameras.Camera
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 为绑定器安装 PreProcessingPass 的成员（构造除外）
 * @explain[zh-cn] 每个预 pass 子类绑定复用本函数（每个子类独立 metatable，无 __index 继承链），
 * 所有回调按 PreProcessingPass 强转，因此对任意子类实例均可工作。
 * @param[zh-cn] b 目标类绑定器
 * @param[zh-cn] vm 目标虚拟机（Lua 表参数需经此读取）
 *
 * @brief[en] Installs the PreProcessingPass members (except the constructor) on a binder
 * @explain[en] Every pre-pass subclass binding reuses this function (each subclass has its own
 * metatable and there is no __index inheritance chain); the callbacks cast to PreProcessingPass,
 * so they work for any subclass instance.
 * @param[en] b The target class binder
 * @param[en] vm The target virtual machine (needed to read Lua table arguments)
 */
internal func _prebindPrePassMembers(b: LuaClassBinder, vm: LuaVM): Unit {
    // ===== 标识与开关 =====
    b.property("enabled", getter: Some({ref => LuaValue.of(ref.cast<PreProcessingPass>().enabled)}),
        setter: Some({ref, v => ref.cast<PreProcessingPass>().enabled = v.boolValue()}))
    b.property("passName", getter: Some({ref => LuaValue.of(ref.cast<PreProcessingPass>().passName)}))
    // ===== view id =====
    b.method("viewId") {
        ref, _ => match (ref.cast<PreProcessingPass>().viewId()) {
            case Some(id) => [LuaValue.of(Int64(id))]
            case None => [LuaValue.Nil]
        }
    }
    b.method("assignViewId") {
        ref, args =>
            ref.cast<PreProcessingPass>().assignViewId(UInt16(prebindInt(args, 0) & 0xFFFF))
            Array<LuaValue>()
    }
    // ===== 挂载与执行 =====
    b.method("onAttach") {
        ref, args =>
            ref.cast<PreProcessingPass>().onAttach(prebindAs<PreProcessingPipeline>(args, 0))
            Array<LuaValue>()
    }
    b.method("prepare") {
        ref, args =>
            ref
                .cast<PreProcessingPass>()
                .prepare(prebindAs<ThreeRenderer>(args, 0), prebindAs<Scene>(args, 1),
                    prebindAs<Camera>(args, 2), UInt16(prebindInt(args, 3) & 0xFFFF), prebindInt(args, 4),
                    prebindInt(args, 5))
            Array<LuaValue>()
    }
    b.method("setSize") {
        ref, args =>
            ref.cast<PreProcessingPass>().setSize(prebindInt(args, 0), prebindInt(args, 1))
            Array<LuaValue>()
    }
    // ===== IReleasable =====
    b.property("releasable", getter: Some({ref => LuaValue.of(ref.cast<PreProcessingPass>().releasable)}))
    b.method("release") {
        ref, _ => [LuaValue.of(ref.cast<PreProcessingPass>().release())]
    }
}

/**
 * @brief[zh-cn] 安装 PreProcessingPass 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.preprocessing.PreProcessingPass）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of PreProcessingPass
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.preprocessing.PreProcessingPass)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installPreProcessingPass(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.preprocessing.PreProcessingPass")
    b.constructor {
        args => PreProcessingPass(passName: prebindStr(args, 0))
    }
    _prebindPrePassMembers(b, vm)
    b.install(vm)
}
