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
 * @file[zh-cn] PreProcessingShaders 预处理 pass 内部着色器注册模块
 * @brief[zh-cn] 预渲染 pass（场景深度等）专用着色器的注册表
 * @explain[zh-cn] 与 postprocessing/PostProcessingShaders 对称：预渲染 pass 的着色器
 *          收敛在 preprocessing 包内，经 ThreeRenderer.makeShaderProgram 工厂创建
 *          （引用类型 IShaderProgram，不直接依赖 bgfx），形成
 *          preprocessing → renderers.ThreeRenderer 的单向依赖，无循环依赖。
 *
 * @file[en] PreProcessingShaders pre-processing pass internal shader registry
 * @brief[en] Registry for shaders dedicated to pre-render passes (e.g. scene depth)
 * @explain[en] Symmetric to postprocessing/PostProcessingShaders: pre-render pass shaders
 *          live in the preprocessing package, created through the ThreeRenderer.makeShaderProgram
 *          factory (referenced as IShaderProgram, no direct bgfx dependency), forming a one-way
 *          preprocessing → renderers.ThreeRenderer dependency with no cycles.
 *
 * @package three.renderers.preprocessing
 */
package three.renderers.preprocessing

import three.renderers.ThreeRenderer
import three.renderers._interfaces.IShaderProgram
import std.collection.*

/**
 * 场景线性深度 VS：把相机空间线性深度（正值）经 varying 传给 FS。
 * 与着色器约定一致：`-(u_view * worldPos).z` 为相机前方距离。
 */
let PRE_SCENE_DEPTH_VS = """
$input a_position
$output v_viewZ

#include <bgfx_shader.sh>

void main()
{
    vec4 worldPos = mul(u_model[0], vec4(a_position, 1.0));
    gl_Position = mul(u_viewProj, worldPos);
    v_viewZ = vec3(-(mul(u_view, worldPos)).z, 0.0, 0.0);
}
"""

/**
 * 场景深度 FS：输出归一化线性深度 [0,1]（near→0, far→1），与后处理 `ssaodepth` 编码一致，
 * 便于后处理 pass 直接复用；清屏 1.0 表示无场景几何。
 */
let PRE_SCENE_DEPTH_FS = """
$input v_viewZ

#include <bgfx_shader.sh>

uniform vec4 u_cameraNearFar;

void main()
{
    float viewZ = v_viewZ.x;
    float lin01 = (viewZ - u_cameraNearFar.x) / max(u_cameraNearFar.y - u_cameraNearFar.x, 1e-6);
    lin01 = clamp(lin01, 0.0, 1.0);
    gl_FragColor = vec4(lin01, lin01, lin01, 1.0);
}
"""

/**
 * 场景线性深度 varying def。
 */
let PRE_SCENE_DEPTH_VARYING_DEF = """
vec3 v_viewZ : TEXCOORD0;
vec3 a_position : POSITION;
"""

/**
 * 场景法线 VS：把顶点法线经 model → view 变换得到 view 空间法线。
 */
let PRE_SCENE_NORMALS_VS = """
$input a_position, a_normal
$output v_normal

#include <bgfx_shader.sh>

void main()
{
    vec4 worldPos = mul(u_model[0], vec4(a_position, 1.0));
    gl_Position = mul(u_viewProj, worldPos);
    // 用 mat4 变换法线（w=0），避免 mat3(mat4) 在 shaderc 跨后端转换的兼容风险
    vec3 worldNormal = normalize(mul(u_model[0], vec4(a_normal, 0.0)).xyz);
    v_normal = normalize(mul(u_view, vec4(worldNormal, 0.0)).xyz);
}
"""

/**
 * 场景法线 FS：view 空间法线编码为 0.5+0.5（与后处理 normal pass 编码一致）。
 */
let PRE_SCENE_NORMALS_FS = """
$input v_normal

#include <bgfx_shader.sh>

void main()
{
    gl_FragColor = vec4(normalize(v_normal) * 0.5 + 0.5, 1.0);
}
"""

/**
 * 场景法线 varying def。
 */
let PRE_SCENE_NORMALS_VARYING_DEF = """
vec3 v_normal : TEXCOORD0;
vec3 a_position : POSITION;
vec3 a_normal : NORMAL;
"""

/**
 * @brief[zh-cn] 预处理 pass 内部着色器注册表
 * @explain[zh-cn] 惰性初始化、幂等；键为注册名（如 "scenedepth"）。
 *
 * @brief[en] Pre-processing pass internal shader registry
 * @explain[en] Lazily initialized and idempotent; keyed by registration name (e.g. "scenedepth").
 */
public class PreProcessingShaders {
    private static var programs: HashMap<String, IShaderProgram> = HashMap<String, IShaderProgram>()

    /**
     * @brief[zh-cn] 取预渲染 shader 程序（未注册返回 None）
     * @param[zh-cn] name 注册名
     * @return[zh-cn] 着色器程序或 None
     *
     * @brief[en] Gets a pre-render shader program (None when unregistered)
     * @param[en] name Registration name
     * @return[en] Shader program or None
     */
    public static func get(name: String): ?IShaderProgram {
        PreProcessingShaders.initialize()
        return programs.get(name)
    }

    /**
     * @brief[zh-cn] 注册全部预渲染 shader（幂等）
     *
     * @brief[en] Registers all pre-render shaders (idempotent)
     */
    public static func initialize(): Unit {
        if (programs.size > 0) {
            return
        }
        programs.add("scenedepth",
            ThreeRenderer.makeShaderProgram("scenedepth", PRE_SCENE_DEPTH_VS, PRE_SCENE_DEPTH_FS,
                varyingDef: PRE_SCENE_DEPTH_VARYING_DEF))
        programs.add("scenenormals",
            ThreeRenderer.makeShaderProgram("scenenormals", PRE_SCENE_NORMALS_VS, PRE_SCENE_NORMALS_FS,
                varyingDef: PRE_SCENE_NORMALS_VARYING_DEF))
    }
}
