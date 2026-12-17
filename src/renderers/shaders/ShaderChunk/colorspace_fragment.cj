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
 * @file[zh-cn] colorspace_fragment.cj ShaderChunk GLSL 片段
 * @brief[zh-cn] colorspace_fragment：输出颜色空间编码（sRGB OETF）的应用入口
 * @explain[zh-cn] 该 GLSL 片段由 ShaderLib 在构建完整着色器程序时按需拼接；
 *               在 bgfx4cj 渲染后端中，由 BgfxShader/BgfxShaderCache 在运行时
 *               拼接为完整 GLSL 源码后交给 bgfx4j 封装的 shaderc API 编译。
 *
 * @file[en] colorspace_fragment.cj ShaderChunk GLSL fragment
 * @brief[en] colorspace_fragment: output color space encoding (sRGB OETF) entry point
 * @explain[en] This GLSL chunk is spliced into the full shader program by ShaderLib
 *              on demand; in the bgfx4cj render backend, BgfxShader/BgfxShaderCache
 *              assemble the complete GLSL source at runtime and hand it to the
 *              shaderc API wrapped by bgfx4j for compilation.
 */
package three.renderers.shaders.ShaderChunk

/**
 * @brief[zh-cn] colorspace_fragment GLSL 片段字符串：当 SRGB_OUTPUT 宏开启时，
 *               对片元输出颜色应用 sRGB 传递 OETF（线性 → sRGB 编码）
 *
 * @brief[en] colorspace_fragment GLSL chunk string: applies the sRGB transfer OETF
 *            (linear → sRGB encoding) to the fragment output color when the
 *            SRGB_OUTPUT macro is defined
 */
public const colorspace_fragment: String = #"
#ifdef SRGB_OUTPUT
	gl_FragColor.rgb = sRGBTransferOETF( gl_FragColor.rgb );
#endif
"#
