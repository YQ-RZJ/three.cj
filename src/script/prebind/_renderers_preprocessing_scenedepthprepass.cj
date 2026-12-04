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
 * @file[zh-cn] renderers_preprocessing_scenedepthprepass 场景线性深度预 pass
 * SceneDepthPrePass 的 Lua 绑定（three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.preprocessing.SceneDepthPrePass 绑定为 Lua 类型
 * @explain[zh-cn] 构造 new()；复用 _prebindPrePassMembers 安装 PreProcessingPass 基类成员（Lua 类表
 * 没有继承），并暴露常量 SAMPLER_NAME / PARAMS_UNIFORM / TEXTURE_STAGE（按 staticMethod 取值）。
 * 注册到 PreProcessingPipeline 后，框架在每主视主 pass 前自动渲染并登记产物。
 * 使用前提：setSize / release 会触达 GPU 资源，必须由引擎完成渲染后端初始化后调用；
 * 构造与属性读写可安全调用。
 * 跳过成员：引擎内部的几何缓冲缓存与着色器管理字段均为 private，不对脚本暴露。
 *
 * @file[en] renderers_preprocessing_scenedepthprepass  Lua binding of the scene linear-depth
 * pre-pass (three.script.prebind)
 * @brief[en] Binds three.renderers.preprocessing.SceneDepthPrePass as a Lua type
 * @explain[en] Constructor new(); reuses _prebindPrePassMembers to install the PreProcessingPass
 * base members (Lua class tables have no inheritance), and exposes the constants SAMPLER_NAME /
 * PARAMS_UNIFORM / TEXTURE_STAGE (read as staticMethods).
 * Once registered on a PreProcessingPipeline, the framework renders and registers the output before
 * each main view's main pass.
 * Precondition: setSize / release touch GPU resources and may only be called after the engine has
 * finished render-backend initialization; construction and property access are safe.
 * Skipped members: the engine-internal geometry buffer cache and shader management fields are
 * private and not exposed to scripts.
 */
package three.script.prebind

import three.renderers.preprocessing.*
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 安装 SceneDepthPrePass 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.preprocessing.SceneDepthPrePass）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of SceneDepthPrePass
 * @param[en] vm The target virtual machine (class table at
 * three.renderers.preprocessing.SceneDepthPrePass)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installSceneDepthPrePass(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.preprocessing.SceneDepthPrePass")
    // ===== 构造 =====
    b.constructor {_ => SceneDepthPrePass()}
    // ===== PreProcessingPass 基类成员 =====
    _prebindPrePassMembers(b, vm)
    // ===== 常量（按函数取值） =====
    b.staticMethod("SAMPLER_NAME") {_ => [LuaValue.of(SceneDepthPrePass.SAMPLER_NAME)]}
    b.staticMethod("PARAMS_UNIFORM") {_ => [LuaValue.of(SceneDepthPrePass.PARAMS_UNIFORM)]}
    b.staticMethod("TEXTURE_STAGE") {_ => [LuaValue.of(Int64(SceneDepthPrePass.TEXTURE_STAGE))]}
    b.install(vm)
}
