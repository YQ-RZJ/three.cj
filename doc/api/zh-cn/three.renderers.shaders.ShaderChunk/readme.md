# 包 three.renderers.shaders.ShaderChunk 

## API列表

### 变量与常量
|  名称   | 描述  |
|  ----  | ----  |
|[alphahash_fragment](./变量与常量.md#const-alphahash_fragment)|alphahash_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[alphahash_pars_fragment](./变量与常量.md#const-alphahash_pars_fragment)|alphahash_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[alphamap_fragment](./变量与常量.md#const-alphamap_fragment)|alphamap_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[alphamap_pars_fragment](./变量与常量.md#const-alphamap_pars_fragment)|alphamap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[alphatest_fragment](./变量与常量.md#const-alphatest_fragment)|alphatest_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[alphatest_pars_fragment](./变量与常量.md#const-alphatest_pars_fragment)|alphatest_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[aomap_fragment](./变量与常量.md#const-aomap_fragment)|aomap_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[aomap_pars_fragment](./变量与常量.md#const-aomap_pars_fragment)|aomap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[batching_pars_vertex](./变量与常量.md#const-batching_pars_vertex)|batching_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[batching_vertex](./变量与常量.md#const-batching_vertex)|batching_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[begin_vertex](./变量与常量.md#const-begin_vertex)|begin_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[beginnormal_vertex](./变量与常量.md#const-beginnormal_vertex)|beginnormal_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[bgfx_pbr_pars](./变量与常量.md#const-bgfx_pbr_pars)|bgfx PBR 辅助函数 GLSL 片段字符串|
|[bsdfs](./变量与常量.md#const-bsdfs)|bsdfs GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[bumpmap_pars_fragment](./变量与常量.md#const-bumpmap_pars_fragment)|bumpmap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[clearcoat_normal_fragment_begin](./变量与常量.md#const-clearcoat_normal_fragment_begin)|clearcoat_normal_fragment_begin GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[clearcoat_normal_fragment_maps](./变量与常量.md#const-clearcoat_normal_fragment_maps)|clearcoat_normal_fragment_maps GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[clearcoat_pars_fragment](./变量与常量.md#const-clearcoat_pars_fragment)|clearcoat_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[clipping_planes_fragment](./变量与常量.md#const-clipping_planes_fragment)|clipping_planes_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[clipping_planes_pars_fragment](./变量与常量.md#const-clipping_planes_pars_fragment)|clipping_planes_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[clipping_planes_pars_vertex](./变量与常量.md#const-clipping_planes_pars_vertex)|clipping_planes_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[clipping_planes_vertex](./变量与常量.md#const-clipping_planes_vertex)|clipping_planes_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[color_fragment](./变量与常量.md#const-color_fragment)|color_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[color_pars_fragment](./变量与常量.md#const-color_pars_fragment)|color_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[color_pars_vertex](./变量与常量.md#const-color_pars_vertex)|color_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[color_vertex](./变量与常量.md#const-color_vertex)|color_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[colorspace_fragment](./变量与常量.md#const-colorspace_fragment)|colorspace_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[colorspace_pars_fragment](./变量与常量.md#const-colorspace_pars_fragment)|colorspace_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。  边界说明：本引擎的 sRGB 输出编码统一由 OutputPass 完成（其 OUTPUT_FS 在 SRGB_TRANSFER 宏下执行 pow(color, 1/2.2) 的 sRGB OETF），主渲染管线的材质着色器不在此处做 sRGB 编解码， 故 linearToOutputTexel 保持恒等（空宏）。若后续需要在材质着色器内直接输出 sRGB， 需恢复 sRGBTransferOETF 并验证 bgfx GLSL→HLSL 翻译器对 mix/pow 嵌套的兼容性 （此前 HLSL 编译报 X3014 参数数量错误）。|
|[common](./变量与常量.md#const-common)|common GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[cube_uv_reflection_fragment](./变量与常量.md#const-cube_uv_reflection_fragment)|cube_uv_reflection_fragment GLSL 片段字符串  ★CubeUV 图集布局（与 PMREMGenerator 的常量一一对应，改动必须两边同步）： - 共 5 个 mip 层级，面尺寸 faceSize = 256 / 128 / 64 / 32 / 16（level 0 最清晰）； - 每层平面为 3 列 × 2 行 的 faceSize 方块（face 0,1,2 → 第 0 行；face 3,4,5 → 第 1 行）； - 各层自上而下堆叠，y 偏移依次为 0 / 512 / 768 / 896 / 960； - 图集总尺寸 768 × 992； - 单像素采样点为 texel 中心（uv * (faceSize - 1) + 0.5），配合 ClampToEdge + LinearFilter。 使用仓颉三引号多行字符串语法 `"""..."""`。|
|[default_fragment](./变量与常量.md#const-default_fragment)|default_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[default_vertex](./变量与常量.md#const-default_vertex)|default_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[defaultnormal_vertex](./变量与常量.md#const-defaultnormal_vertex)|defaultnormal_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[displacementmap_pars_vertex](./变量与常量.md#const-displacementmap_pars_vertex)|displacementmap_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[displacementmap_vertex](./变量与常量.md#const-displacementmap_vertex)|displacementmap_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[dithering_fragment](./变量与常量.md#const-dithering_fragment)|dithering_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[dithering_pars_fragment](./变量与常量.md#const-dithering_pars_fragment)|dithering_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[emissivemap_fragment](./变量与常量.md#const-emissivemap_fragment)|emissivemap_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[emissivemap_pars_fragment](./变量与常量.md#const-emissivemap_pars_fragment)|emissivemap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[envmap_common_pars_fragment](./变量与常量.md#const-envmap_common_pars_fragment)|envmap_common_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[envmap_fragment](./变量与常量.md#const-envmap_fragment)|envmap_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[envmap_pars_fragment](./变量与常量.md#const-envmap_pars_fragment)|envmap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[envmap_pars_vertex](./变量与常量.md#const-envmap_pars_vertex)|envmap_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[envmap_physical_pars_fragment](./变量与常量.md#const-envmap_physical_pars_fragment)|envmap_physical_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[envmap_vertex](./变量与常量.md#const-envmap_vertex)|envmap_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[fog_fragment](./变量与常量.md#const-fog_fragment)|fog_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[fog_pars_fragment](./变量与常量.md#const-fog_pars_fragment)|fog_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[fog_pars_vertex](./变量与常量.md#const-fog_pars_vertex)|fog_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[fog_vertex](./变量与常量.md#const-fog_vertex)|fog_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[gradientmap_pars_fragment](./变量与常量.md#const-gradientmap_pars_fragment)|gradientmap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[iridescence_fragment](./变量与常量.md#const-iridescence_fragment)|iridescence_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[iridescence_pars_fragment](./变量与常量.md#const-iridescence_pars_fragment)|iridescence_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lightmap_pars_fragment](./变量与常量.md#const-lightmap_pars_fragment)|lightmap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lightprobes_pars_fragment](./变量与常量.md#const-lightprobes_pars_fragment)|lightprobes_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_fragment_begin](./变量与常量.md#const-lights_fragment_begin)|lights_fragment_begin GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_fragment_end](./变量与常量.md#const-lights_fragment_end)|lights_fragment_end GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_fragment_maps](./变量与常量.md#const-lights_fragment_maps)|lights_fragment_maps GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_lambert_fragment](./变量与常量.md#const-lights_lambert_fragment)|lights_lambert_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_lambert_pars_fragment](./变量与常量.md#const-lights_lambert_pars_fragment)|lights_lambert_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_pars](./变量与常量.md#const-lights_pars)|lights_pars GLSL 片段字符串|
|[lights_pars_begin](./变量与常量.md#const-lights_pars_begin)|lights_pars_begin GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_phong_fragment](./变量与常量.md#const-lights_phong_fragment)|lights_phong_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_phong_pars_fragment](./变量与常量.md#const-lights_phong_pars_fragment)|lights_phong_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_physical_fragment](./变量与常量.md#const-lights_physical_fragment)|lights_physical_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_physical_pars_fragment](./变量与常量.md#const-lights_physical_pars_fragment)|lights_physical_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_toon_fragment](./变量与常量.md#const-lights_toon_fragment)|lights_toon_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[lights_toon_pars_fragment](./变量与常量.md#const-lights_toon_pars_fragment)|lights_toon_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[logdepthbuf_fragment](./变量与常量.md#const-logdepthbuf_fragment)|logdepthbuf_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[logdepthbuf_pars_fragment](./变量与常量.md#const-logdepthbuf_pars_fragment)|logdepthbuf_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[logdepthbuf_pars_vertex](./变量与常量.md#const-logdepthbuf_pars_vertex)|logdepthbuf_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[logdepthbuf_vertex](./变量与常量.md#const-logdepthbuf_vertex)|logdepthbuf_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[map_fragment](./变量与常量.md#const-map_fragment)|map_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[map_pars_fragment](./变量与常量.md#const-map_pars_fragment)|map_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[map_particle_fragment](./变量与常量.md#const-map_particle_fragment)|map_particle_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[map_particle_pars_fragment](./变量与常量.md#const-map_particle_pars_fragment)|map_particle_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[metalnessmap_fragment](./变量与常量.md#const-metalnessmap_fragment)|metalnessmap_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[metalnessmap_pars_fragment](./变量与常量.md#const-metalnessmap_pars_fragment)|metalnessmap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[morphcolor_vertex](./变量与常量.md#const-morphcolor_vertex)|morphcolor_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[morphinstance_vertex](./变量与常量.md#const-morphinstance_vertex)|morphinstance_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[morphnormal_vertex](./变量与常量.md#const-morphnormal_vertex)|morphnormal_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[morphtarget_pars_vertex](./变量与常量.md#const-morphtarget_pars_vertex)|morphtarget_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[morphtarget_vertex](./变量与常量.md#const-morphtarget_vertex)|morphtarget_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[normal_fragment](./变量与常量.md#const-normal_fragment)|normal_fragment GLSL 片段字符串|
|[normal_fragment_begin](./变量与常量.md#const-normal_fragment_begin)|normal_fragment_begin GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[normal_fragment_maps](./变量与常量.md#const-normal_fragment_maps)|normal_fragment_maps GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[normal_pars_fragment](./变量与常量.md#const-normal_pars_fragment)|normal_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[normal_pars_vertex](./变量与常量.md#const-normal_pars_vertex)|normal_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[normal_vertex](./变量与常量.md#const-normal_vertex)|normal_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[normalmap_pars_fragment](./变量与常量.md#const-normalmap_pars_fragment)|normalmap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[opaque_fragment](./变量与常量.md#const-opaque_fragment)|opaque_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[output_fragment](./变量与常量.md#const-output_fragment)|output_fragment GLSL 片段字符串|
|[packing](./变量与常量.md#const-packing)|packing GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[premultiplied_alpha_fragment](./变量与常量.md#const-premultiplied_alpha_fragment)|premultiplied_alpha_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[project_vertex](./变量与常量.md#const-project_vertex)|project_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[roughnessmap_fragment](./变量与常量.md#const-roughnessmap_fragment)|roughnessmap_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[roughnessmap_pars_fragment](./变量与常量.md#const-roughnessmap_pars_fragment)|roughnessmap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[shadow_blur_vertex](./变量与常量.md#const-shadow_blur_vertex)|HBlur/VBlur pass 顶点着色器 chunk。  预计算 9 个采样点 UV 坐标，通过 varying 传入 fragment： v_texcoord0（中心）+ v_texcoord1..4（8 个偏移）  HBlur: UV 偏移方向 = 水平（u 增减） VBlur: UV 偏移方向 = 垂直（v 增减）  由编译期 #define HBLUR_PASS / VBLUR_PASS 切换偏移方向。|
|[shadow_common](./变量与常量.md#const-shadow_common)|shadow_common GLSL 片段字符串|
|[shadow_hblur_fragment](./变量与常量.md#const-shadow_hblur_fragment)|HBlur pass 片段着色器 chunk（水平 9-tap Gaussian）。  RGBA 路径：gl_FragColor = blur9(s_shadowMap0, ...) VSM 路径：gl_FragColor = blur9VSM(s_shadowMap0, ...)  9 个采样点 UV 坐标由 vertex 端预计算，通过 varying 传入： v_texcoord0（中心）+ v_texcoord1..4（8 个偏移）|
|[shadow_packdepth_fragment](./变量与常量.md#const-shadow_packdepth_fragment)|PackDepth pass 片段着色器 chunk。  四种变体由编译期 #define 切换： - SHADOWMAP_TYPE_VSM：打包为 depth + depth²（2× half float） - SM_LINEAR：使用线性光空间距离而非透视 Z 倒数  RGBA 路径：gl_FragColor = packFloatToRgba(depth) VSM 路径：gl_FragColor = vec4(packHalfFloat(depth), packHalfFloat(depth*depth))|
|[shadow_packdepth_vertex](./变量与常量.md#const-shadow_packdepth_vertex)|PackDepth pass 顶点着色器 chunk。  InvZ 模式（默认）：depth = v_position.z / v_position.w * 0.5 + 0.5 Linear 模式：depth = v_depth（由 vertex 端预先计算的线性光空间距离）  顶点着色器仅负责传递 v_position（NDC）和 v_depth（线性深度）， 打包逻辑在 fragment 端完成。|
|[shadow_unpackdepth_fragment](./变量与常量.md#const-shadow_unpackdepth_fragment)|UnpackDepth pass 片段着色器 chunk（debug 用）。  RGBA 路径：depth = unpackRgbaToFloat(texture2D(s_shadowMap0, v_texcoord0)) VSM 路径：depth = unpackHalfFloat(texture2D(s_shadowMap0, v_texcoord0).rg)  可视化：gl_FragColor = vec4(pow(depth, u_depthValuePow))|
|[shadow_vblur_fragment](./变量与常量.md#const-shadow_vblur_fragment)|VBlur pass 片段着色器 chunk（垂直 9-tap Gaussian）。  实现与 HBlur 完全一致（9-tap Gaussian），区别仅在于 vertex 端 UV 偏移方向（水平 vs 垂直）。|
|[shadowmap_fragment](./变量与常量.md#const-shadowmap_fragment)|shadowmap_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[shadowmap_pars_fragment](./变量与常量.md#const-shadowmap_pars_fragment)|shadowmap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[shadowmap_pars_vertex](./变量与常量.md#const-shadowmap_pars_vertex)|shadowmap_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[shadowmap_vertex](./变量与常量.md#const-shadowmap_vertex)|shadowmap_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[shadowmask_pars_fragment](./变量与常量.md#const-shadowmask_pars_fragment)|shadowmask_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[skinbase_vertex](./变量与常量.md#const-skinbase_vertex)|skinbase_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[skinning_pars_vertex](./变量与常量.md#const-skinning_pars_vertex)|skinning_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[skinning_vertex](./变量与常量.md#const-skinning_vertex)|skinning_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[skinnormal_vertex](./变量与常量.md#const-skinnormal_vertex)|skinnormal_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[specularmap_fragment](./变量与常量.md#const-specularmap_fragment)|specularmap_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[specularmap_pars_fragment](./变量与常量.md#const-specularmap_pars_fragment)|specularmap_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[tonemapping_fragment](./变量与常量.md#const-tonemapping_fragment)|tonemapping_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[tonemapping_pars_fragment](./变量与常量.md#const-tonemapping_pars_fragment)|tonemapping_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[transmission_fragment](./变量与常量.md#const-transmission_fragment)|transmission_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[transmission_pars_fragment](./变量与常量.md#const-transmission_pars_fragment)|transmission_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[uv_pars_fragment](./变量与常量.md#const-uv_pars_fragment)|uv_pars_fragment GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[uv_pars_vertex](./变量与常量.md#const-uv_pars_vertex)|uv_pars_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[uv_vertex](./变量与常量.md#const-uv_vertex)|uv_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|
|[worldpos_vertex](./变量与常量.md#const-worldpos_vertex)|worldpos_vertex GLSL 片段字符串  使用仓颉三引号多行字符串语法 `"""..."""`。|

