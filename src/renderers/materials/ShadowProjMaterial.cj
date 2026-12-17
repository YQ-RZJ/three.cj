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
 * @file[zh-cn] 阴影投影UV可视化材质
 * @brief[zh-cn] 阴影投影UV可视化材质（bgfx4cj扩展），输出阴影UV覆盖范围
 * @explain[zh-cn]
 * 通用引擎无对应材质（bgfx4cj 扩展）。把 receiver 顶点经 directionalShadowMatrix 投影后的 xy 当颜色输出，
 * 顶点位置体现 UV 覆盖范围。
 * 用于 debug mode 7：验证阴影矩阵是否正确把世界坐标变换到 [0,1]² 阴影 UV 空间。
 * 关联 ShaderLibs 程序名 "shadowproj"。
 *
 * @file[en] Shadow Projection UV Material
 * @brief[en] Shadow projection UV visualization material (bgfx4cj extension), outputs shadow UV coverage
 * @explain[en]
 * No mainstream engine counterpart (bgfx4cj extension). Outputs the xy of receiver vertices after projection by directionalShadowMatrix as color,
 * with vertex positions showing UV coverage.
 * Used in debug mode 7 to verify that the shadow matrix correctly transforms world coordinates to [0,1]² shadow UV space.
 * Associated ShaderLibs program name "shadowproj".
 */
package three.renderers.materials

import three._vendor.fastjson.*
import three._vendor.fastjson.macros.*
import three._vendor.fastjson.stream.*

/**
 * @brief[zh-cn] 阴影投影UV可视化材质，输出阴影UV覆盖范围
 * @explain[zh-cn]
 * 通用引擎无对应材质（bgfx4cj 扩展）。用于 debug mode 7：验证阴影矩阵是否正确把世界坐标变换到 [0,1]² 阴影 UV 空间。
 *
 * @brief[en] Shadow projection UV visualization material, outputs shadow UV coverage
 * @explain[en]
 * No mainstream engine counterpart (bgfx4cj extension). Used in debug mode 7 to verify that the shadow matrix correctly
 * transforms world coordinates to [0,1]² shadow UV space.
 */
@JsonAdapter[polymorphic = true ; ignorePrivate = true ; withSuperClass = Material]
public class ShadowProjMaterial <: Material {
    /**
     * @brief[zh-cn] 构造一个新的阴影投影UV可视化材质
     *
     * @brief[en] Construct a new shadow projection UV material
     */
    public init() {
        super()
        this.kind = "ShadowProjMaterial"
        this.transparent = false
    }

    /**
     * @brief[zh-cn] 将给定ShadowProjMaterial的属性复制到本实例
     * @param[zh-cn] source 源材质
     * @return[zh-cn] 本实例
     *
     * @brief[en] Copy the properties from the given ShadowProjMaterial to this instance
     * @param[en] source Source material
     * @return[en] This instance
     */
    public func copy(source: ShadowProjMaterial): ShadowProjMaterial {
        super.copy(source)
        return this
    }
}
