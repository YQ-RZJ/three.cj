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
 * @file[zh-cn] colorspace_pars_fragment.cj ShaderChunk GLSL 片段
 * @brief[zh-cn] colorspace_pars_fragment：输出颜色空间编码相关的 GLSL 函数定义（pars 部分）
 * @explain[zh-cn] 该 GLSL 片段由 ShaderLib 在构建完整着色器程序时按需拼接；
 *               在 bgfx4cj 渲染后端中，由 BgfxShader/BgfxShaderCache 在运行时
 *               拼接为完整 GLSL 源码后交给 bgfx4j 封装的 shaderc API 编译。
 *
 * @file[en] colorspace_pars_fragment.cj ShaderChunk GLSL fragment
 * @brief[en] colorspace_pars_fragment: GLSL function definitions (pars part) for output color space encoding
 * @explain[en] This GLSL chunk is spliced into the full shader program by ShaderLib
 *              on demand; in the bgfx4cj render backend, BgfxShader/BgfxShaderCache
 *              assemble the complete GLSL source at runtime and hand it to the
 *              shaderc API wrapped by bgfx4j for compilation.
 */
package three.renderers.shaders.ShaderChunk

/**
 * @brief[zh-cn] colorspace_pars_fragment GLSL 片段字符串：提供 LinearTransferOETF（恒等）
 *               与精确 sRGB OETF（sRGBTransferOETF）函数定义
 * @explain[zh-cn] 边界说明（线性工作空间的两条输出链路）：
 * - 直出屏幕（Renderer.render → present=true）：材质着色器变体带 SRGB_OUTPUT=1，
 *   colorspace_fragment 调用 sRGBTransferOETF 把线性颜色编码到 UNORM 交换链；
 * - 后处理链（RenderPass 写入 RGBA16F 线性 RT）：材质着色器不带 SRGB_OUTPUT，保持线性输出，
 *   最终由 OutputPass 统一做色调映射 + sRGB OETF 编码后上屏。
 * 因此 sRGB 编码只在最终写屏幕的环节执行一次，避免双重编码。
 *
 * @brief[en] colorspace_pars_fragment GLSL chunk string: provides LinearTransferOETF
 *            (identity) and the exact sRGB OETF (sRGBTransferOETF) function definitions
 * @explain[en] Boundary notes (two output paths of the linear working color space):
 * - Direct-to-screen (Renderer.render → present=true): the material shader variant
 *   defines SRGB_OUTPUT=1, and colorspace_fragment calls sRGBTransferOETF to encode
 *   linear colors into the UNORM swapchain;
 * - Post-processing chain (RenderPass writes into a linear RGBA16F RT): the material
 *   shader has no SRGB_OUTPUT and stays linear; OutputPass finally applies tone mapping
 *   + sRGB OETF encoding before presenting to the screen.
 * sRGB encoding therefore happens exactly once, at the final screen-writing stage,
 * avoiding double encoding.
 */
public const colorspace_pars_fragment: String = #"

vec4 LinearTransferOETF( in vec4 value ) {
	return value;
}

// 精确 sRGB OETF（线性 → sRGB，piecewise 标准曲线；逐分量三元避免 HLSL 对 mix/pow 嵌套的兼容问题）
vec3 sRGBTransferOETF( in vec3 value ) {
	vec3 lo = value * 12.92;
	vec3 hi = 1.055 * pow( max( value, vec3( 0.0, 0.0, 0.0 ) ), vec3( 1.0 / 2.4, 1.0 / 2.4, 1.0 / 2.4 ) ) - vec3( 0.055, 0.055, 0.055 );
	return vec3(
		value.r <= 0.0031308 ? lo.r : hi.r,
		value.g <= 0.0031308 ? lo.g : hi.g,
		value.b <= 0.0031308 ? lo.b : hi.b
	);
}

#define linearToOutputTexel
"#
