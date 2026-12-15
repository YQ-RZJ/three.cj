# 包 three.renderers.postprocessing 

## API列表

### 类
|  名称   | 描述  |
|  ----  | ----  |
|[ClearMaskPass](./类/ClearMaskPass.md#class-clearmaskpass)|清遮罩 pass|
|[ClearPass](./类/ClearPass.md#class-clearpass)|清屏 pass|
|[CubeTexturePass](./类/CubeTexturePass.md#class-cubetexturepass)|立方体贴图背景 pass|
|[EffectComposer](./类/EffectComposer.md#class-effectcomposer)|后处理 pass 链调度器|
|[FullScreenQuad](./类/FullScreenQuad.md#class-fullscreenquad)|全屏四边形共享资源|
|[MaskPass](./类/MaskPass.md#class-maskpass)|遮罩 pass|
|[OutputPass](./类/OutputPass.md#class-outputpass)|输出 pass|
|[Pass](./类/Pass.md#class-pass)|后处理 pass 抽象基类|
|[PostProcessingShaders](./类/PostProcessingShaders.md#class-postprocessingshaders)|后处理内部 shader 注册表。  各后处理 shader 的注册与使用（按效果族组织）。 取代此前从 ShaderLibs.get() 取后处理 shader 的方式。|
|[RenderPass](./类/RenderPass.md#class-renderpass)|场景渲染 pass|
|[SSAARenderPass](./类/SSAARenderPass.md#class-ssaarenderpass)|超采样抗锯齿渲染 pass|
|[SavePass](./类/SavePass.md#class-savepass)|保存 pass|
|[ScenePass](./类/ScenePass.md#class-scenepass)|基础 3D 场景后处理 pass 基类|
|[ShaderPass](./类/ShaderPass.md#class-shaderpass)|通用 shader pass|
|[TexturePass](./类/TexturePass.md#class-texturepass)|贴纹理 pass|

### 变量与常量
|  名称   | 描述  |
|  ----  | ----  |
|[JITTER_VECTORS](./变量与常量.md#let-jitter_vectors)|Jitter 向量表。 索引 = sampleLevel，值为该 sampleLevel 下所有 jitter 偏移量（整数，需 ×0.0625=1/16 映射到 [-0.5,0.5)）。|

