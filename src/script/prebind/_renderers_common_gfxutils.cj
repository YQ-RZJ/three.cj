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
 * @file[zh-cn] renderers_common_gfxutils gfx 编组工具类 GfxUtils 的 Lua 绑定
 * （three.script.prebind）
 * @brief[zh-cn] 将 three.renderers.common.GfxUtils 绑定为 Lua 类型
 * @explain[zh-cn] 绑定两个纯函数静态方法：
 *         - format(v)：后端纹理格式数值 → Gfx 纹理格式（Lua 侧以格式枚举的 value 整数往返）；
 *         - blendFunc(src, dst)：构建 GPU blend state 值（STATE_BLEND_* 常量已 <<12），
 *           Lua 侧以 UInt64 整数往返。
 *         全部为纯计算，不触达渲染后端，可在任何阶段安全调用。
 *
 * @file[en] renderers_common_gfxutils  Lua binding of the gfx marshalling utility class GfxUtils
 * (three.script.prebind)
 * @brief[en] Binds three.renderers.common.GfxUtils
 * @explain[en] Binds two pure-function static methods:
 *         - format(v): backend texture-format value → Gfx texture format (Lua round-trips the
 *           format enum as its integer value);
 *         - blendFunc(src, dst): builds a GPU blend state value (STATE_BLEND_* constants already
 *           <<12); Lua round-trips it as a UInt64 integer.
 *         All are pure computations that never touch the render backend and are safe at any stage.
 */
package three.script.prebind

import three.renderers.common.*
import three.script.vm.*
import three.script.binding.*

/**
 * @brief[zh-cn] 安装 GfxUtils 的 Lua 绑定
 * @param[zh-cn] vm 目标虚拟机（类表安装到 three.renderers.common.GfxUtils）
 * @throws[zh-cn] Exception 同名绑定重复安装时抛出
 *
 * @brief[en] Installs the Lua binding of GfxUtils
 * @param[en] vm The target virtual machine (class table at three.renderers.common.GfxUtils)
 * @throws[en] Exception Thrown when the same bindings are installed twice
 */
public func installGfxUtils(vm: LuaVM): Unit {
    let b = LuaClassBinder.defineClass(vm, "three.renderers.common.GfxUtils")
    b.constructor {_ => GfxUtils()}
    b.staticMethod("format") {
        args => [LuaValue.of(Int64(GfxUtils.format(UInt32(prebindInt(args, 0, default: 74) & 0xFFFFFFFF)).value()))]
    }
    b.staticMethod("blendFunc") {
        args => [LuaValue.of(Int64(GfxUtils.blendFunc(UInt64(prebindInt(args, 0, default: 0)),
            UInt64(prebindInt(args, 1, default: 0)))))]
    }
    b.install(vm)
}
