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
 * @file[zh-cn] renderers_postprocessing_scenepass 基础 3D 场景 pass 的 Lua 绑定
 * （three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.postprocessing.ScenePass 绑定为 Lua 类型并导出子类共用的成员安装函数
 * @explain[zh-cn] 绑定 scene / camera（可读写，对应 3D 场景预渲染的输入）与只读
 * renderWidth / renderHeight（内部分辨率），并复用 _prebindPpPassMembers 安装 Pass 基类成员。
 * 导出 _prebindPpScenePassMembers 供全部 ScenePass 子类（SSAO/SAO/GTAO/SSR/Bokeh/
 * RenderPixelated/Outline/Mask）复用（Lua 类表没有继承，子类必须在 b.install 之前调用它）。
 * 使用前提：setSize / release 等触达 GPU 资源的调用必须由引擎完成渲染后端初始化后才能执行；
 * 构造与 scene/camera 属性读写可安全调用。
 * 跳过成员及原因：
 * - render(...)：参数为抽象层帧缓冲句柄，且渲染由 EffectComposer.render 统一驱动；
 * - 各 protected 基础捕获 pass（renderSceneNormals/renderSceneDepth 等）与 RT 辅助方法为
 *   引擎内部扩展点，不在脚本层暴露。
 *
 * @file[en] renderers_postprocessing_scenepass  Lua binding of the base 3D scene pass
 * (three.script.prebind)
 * @brief[en] Binds three.renderers.postprocessing.ScenePass and exports the shared subclass installer
 * @explain[en] Binds scene / camera (read-write inputs of 3D scene pre-rendering) and the read-only
 * renderWidth / renderHeight (internal resolution), and reuses _prebindPpPassMembers for the Pass
 * base members. _prebindPpScenePassMembers is exported for every ScenePass subclass (SSAO/SAO/GTAO/
 * SSR/Bokeh/RenderPixelated/Outline/Mask) because Lua class tables have no inheritance; subclasses
 * must call it before b.install.
 * Precondition: calls touching GPU resources (setSize / release) require the engine to have
 * finished render-backend initialization; construction and scene/camera access are safe at any time.
 * Skipped members and reasons:
 * - render(...): abstract-layer frame-buffer handles; rendering is driven centrally by
 *   EffectComposer.render;
 * - the protected capture passes (renderSceneNormals/renderSceneDepth etc.) and RT helpers are
 *   engine-internal extension points, not exposed to scripts.
 */
package three.script.prebind

import three.renderers.postprocessing.*
import three.scene.scenegraph.Scene
import three.renderers.cameras.Camera
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 为绑定器安装 ScenePass 的成员（构造除外）
 * @explain[zh-cn] 每个 ScenePass 子类绑定复用本函数（每个子类独立 metatable，无 __index 继承链），
 * 所有回调按 ScenePass 强转，因此对任意子类实例均可工作。
 * @param[zh-cn] b 目标类绑定器
 * @param[zh-cn] vm 目标虚拟机（Lua 表参数需经此读取）
 *
 * @brief[en] Installs the ScenePass members (except the constructor) on a binder
 * @explain[en] Every ScenePass subclass binding reuses this function (each subclass has its own
 * metatable and there is no __index inheritance chain); the callbacks cast to ScenePass, so they
 * work for any subclass instance.
 * @param[en] b The target class binder
 * @param[en] vm The target virtual machine (needed to read Lua table arguments)
 */
internal func _prebindPpScenePassMembers(b: LuaClassBinder, vm: LuaVM): Unit {
    b.property("scene", getter: Some({
        ref => prebindRegister(ref.cast<ScenePass>().scene, "three.scene.scenegraph.Scene")
    }), setter: Some({
        ref, v => ref.cast<ScenePass>().scene = prebindAsValue<Scene>(v)
    }))
    b.property("camera", getter: Some({
        ref => prebindRegister(ref.cast<ScenePass>().camera, "three.renderers.cameras.Camera")
    }), setter: Some({
        ref, v => ref.cast<ScenePass>().camera = prebindAsValue<Camera>(v)
    }))
    b.property("renderWidth", getter: Some({ref => LuaValue.of(ref.cast<ScenePass>().renderWidth)}))
    b.property("renderHeight", getter: Some({ref => LuaValue.of(ref.cast<ScenePass>().renderHeight)}))
}

/**
 * @brief[zh-cn] 安装 ScenePass 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.postprocessing.ScenePass）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of ScenePass
 * @param[en] vm The target virtual machine (class table at three.renderers.postprocessing.ScenePass)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installScenePass(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.postprocessing.ScenePass")
    b.constructor {
        args => ScenePass(prebindAs<Scene>(args, 0), prebindAs<Camera>(args, 1))
    }
    _prebindPpPassMembers(b, vm)
    _prebindPpScenePassMembers(b, vm)
    b.install(vm)
}
