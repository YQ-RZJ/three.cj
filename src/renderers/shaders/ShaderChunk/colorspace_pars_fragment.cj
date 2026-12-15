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
 * @file[zh-cn] colorspace_pars_fragment  ShaderChunk GLSL 片段
 * @brief[zh-cn] ShaderChunk GLSL 片段: colorspace_pars_fragment
 *
 * @file[en] colorspace_pars_fragment  ShaderChunk GLSL fragment
 * @brief[en] ShaderChunk GLSL fragment: colorspace_pars_fragment
 * 该 GLSL 片段由 ShaderLib 在构建完整着色器程序时按需拼接。
 * 在 bgfx4cj 渲染后端中,由 BgfxShader/BgfxShaderCache 在运行时
 * 拼接为完整 GLSL 源码后交给 bgfx4j 封装的 shaderc API 编译。
 */
package three.renderers.shaders.ShaderChunk

/**
 * colorspace_pars_fragment GLSL 片段字符串
 *
 * 使用仓颉三引号多行字符串语法 `"""..."""`。
 *
 * 边界说明：本引擎的 sRGB 输出编码统一由 OutputPass 完成（其 OUTPUT_FS 在 SRGB_TRANSFER
 * 宏下执行 pow(color, 1/2.2) 的 sRGB OETF），主渲染管线的材质着色器不在此处做 sRGB 编解码，
 * 故 linearToOutputTexel 保持恒等（空宏）。若后续需要在材质着色器内直接输出 sRGB，
 * 需恢复 sRGBTransferOETF 并验证 bgfx GLSL→HLSL 翻译器对 mix/pow 嵌套的兼容性
 * （此前 HLSL 编译报 X3014 参数数量错误）。
 */
public const colorspace_pars_fragment: String = #"

vec4 LinearTransferOETF( in vec4 value ) {
	return value;
}

// sRGB 输出编码由 OutputPass 统一处理（见文件头“边界说明”），此处 linearToOutputTexel 为空定义。

#define linearToOutputTexel
"#
