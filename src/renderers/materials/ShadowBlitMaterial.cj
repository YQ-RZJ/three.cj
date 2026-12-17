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
 * @file[zh-cn] 阴影贴图全屏blit材质
 * @brief[zh-cn] 阴影贴图全屏blit材质（bgfx4cj扩展），用全屏四边形采样shadowMap铺满屏幕
 * @explain[zh-cn]
 * 通用引擎无对应材质（bgfx4cj 扩展）。用一个全屏四边形 + 简单 sampler2D 采样把 shadowMap 铺满屏幕。
 * 用于 debug mode 6：直观查看阴影贴图内容是否正确生成。
 * 关联 ShaderLibs 程序名 "shadowblit"。
 *
 * @file[en] Shadow Blit Material
 * @brief[en] Shadow map fullscreen blit material (bgfx4cj extension), samples shadowMap with fullscreen quad
 * @explain[en]
 * No mainstream engine counterpart (bgfx4cj extension). Uses a fullscreen quad with simple sampler2D sampling to fill the screen with the shadow map.
 * Used in debug mode 6 to visually inspect shadow map content.
 * Associated ShaderLibs program name "shadowblit".
 */
package three.renderers.materials

import three._vendor.fastjson.*
import three._vendor.fastjson.macros.*
import three._vendor.fastjson.stream.*

// kind 由 @JsonAdapter 宏按类名生成；缺少该注解时 kind 继承根类返回 "Material"，着色器选择会落入 basic（全白）。
/**
 * @brief[zh-cn] 阴影贴图全屏blit材质，用全屏四边形采样shadowMap铺满屏幕
 * @explain[zh-cn]
 * 通用引擎无对应材质（bgfx4cj 扩展）。用于 debug mode 6：直观查看阴影贴图内容是否正确生成。
 *
 * @brief[en] Shadow map fullscreen blit material, samples shadowMap with fullscreen quad
 * @explain[en]
 * No mainstream engine counterpart (bgfx4cj extension). Used in debug mode 6 to visually inspect shadow map content.
 */
@JsonAdapter[polymorphic = true ; ignorePrivate = true ; withSuperClass = Material]
public class ShadowBlitMaterial <: Material {
    /**
     * @brief[zh-cn] 构造一个新的阴影贴图全屏blit材质
     *
     * @brief[en] Construct a new shadow blit material
     */
    public init() {
        super()
        this.kind = "ShadowBlitMaterial"
        this.transparent = false
    }

    /**
     * @brief[zh-cn] 将给定ShadowBlitMaterial的属性复制到本实例
     * @param[zh-cn] source 源材质
     * @return[zh-cn] 本实例
     *
     * @brief[en] Copy the properties from the given ShadowBlitMaterial to this instance
     * @param[en] source Source material
     * @return[en] This instance
     */
    public func copy(source: ShadowBlitMaterial): ShadowBlitMaterial {
        super.copy(source)
        return this
    }
}
