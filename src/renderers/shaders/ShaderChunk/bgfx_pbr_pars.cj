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
 * @file[zh-cn] bgfx_pbr_pars  ShaderChunk GLSL 片段
 * @brief[zh-cn] ShaderChunk GLSL 片段: bgfx 专用 PBR 辅助函数
 *
 * @file[en] bgfx_pbr_pars  ShaderChunk GLSL fragment
 * @brief[en] ShaderChunk GLSL fragment: bgfx-specific PBR helper functions
 * 该 GLSL 片段由 ShaderLib 在构建完整着色器程序时通过 #include 引用。
 * 包含 GGX 微表面 BRDF、菲涅尔、球谐辐照度、多散射补偿等函数。
 * 使用 bgfx flat vec4 uniform 命名约定（u_xxx），而非 struct 约定。
 */
package three.renderers.shaders.ShaderChunk

/**
 * @brief[zh-cn] bgfx PBR 辅助函数 GLSL 片段字符串
 * @explain[zh-cn] 用于 standard/physical 材质的片段着色器。
 *
 * @brief[en] bgfx PBR helper functions GLSL fragment string
 * @explain[en] Used in standard/physical material fragment shaders.
 */
public const bgfx_pbr_pars: String = #"

// Smith 可见性函数 (GGX 关联形式)
float V_SmithGGXCorrelated(float alpha, float dotNL, float dotNV)
{
    float a2 = alpha * alpha;
    float gv = dotNL * sqrt(a2 + (1.0 - a2) * dotNV * dotNV);
    float gl = dotNV * sqrt(a2 + (1.0 - a2) * dotNL * dotNL);
    return 0.5 / max(gv + gl, 0.0001);
}

// 环境 BRDF 预积分（EnvironmentBRDF + DFGLUT）
vec3 EnvironmentBRDF(vec3 specularColor, float roughness, float dotNV)
{
    vec2 uv = vec2(roughness, dotNV);
    vec2 fab = texture2D(dfgLUT, uv).rg;
    return specularColor * fab.x + vec3_splat(1.0) * fab.y;
}

// 球谐辐照度求值 getShIrradianceAt
vec3 getShIrradianceAt(vec3 normal)
{
    float x = normal.x, y = normal.y, z = normal.z;

    // band 0
    vec3 result = shCoefficients[0].xyz * 0.886227;

    // band 1
    result += shCoefficients[1].xyz * (2.0 * 0.511664) * y;
    result += shCoefficients[2].xyz * (2.0 * 0.511664) * z;
    result += shCoefficients[3].xyz * (2.0 * 0.511664) * x;

    // band 2
    result += shCoefficients[4].xyz * (2.0 * 0.429043) * x * y;
    result += shCoefficients[5].xyz * (2.0 * 0.429043) * y * z;
    result += shCoefficients[6].xyz * (z * z * 0.743125 - 0.247708);
    result += shCoefficients[7].xyz * (2.0 * 0.429043) * x * z;
    result += shCoefficients[8].xyz * 0.429043 * (x * x - y * y);

    return result;
}

// 切线空间基构建 getTangentFrame
mat3 getTangentFrame(vec3 viewDir, vec3 surfNorm, vec2 uv)
{
    vec3 q0 = dFdx(viewDir);
    vec3 q1 = dFdy(viewDir);
    vec2 st0 = dFdx(uv);
    vec2 st1 = dFdy(uv);
    vec3 N = surfNorm;
    vec3 q1perp = cross(q1, N);
    vec3 q0perp = cross(N, q0);
    vec3 T = q1perp * st0.x + q0perp * st1.x;
    vec3 B = q1perp * st0.y + q0perp * st1.y;
    float det = max(dot(T, T), dot(B, B));
    float scale = (det == 0.0) ? 0.0 : inversesqrt(det);
    return mat3(T.x * scale, T.y * scale, T.z * scale, B.x * scale, B.y * scale, B.z * scale, N.x, N.y, N.z);
}
"#
