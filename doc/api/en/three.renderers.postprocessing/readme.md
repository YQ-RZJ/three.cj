# Package three.renderers.postprocessing 

## API List

### Class
|  Name   | Describe  |
|  ----  | ----  |
|[ClearMaskPass](./Class/ClearMaskPass.md#class-clearmaskpass)|Clear-mask pass|
|[ClearPass](./Class/ClearPass.md#class-clearpass)|Clear pass|
|[CubeTexturePass](./Class/CubeTexturePass.md#class-cubetexturepass)|Cube-texture background pass|
|[EffectComposer](./Class/EffectComposer.md#class-effectcomposer)|Post-processing pass chain scheduler|
|[FullScreenQuad](./Class/FullScreenQuad.md#class-fullscreenquad)|Full-screen quad shared resources|
|[MaskPass](./Class/MaskPass.md#class-maskpass)|Mask pass|
|[OutputPass](./Class/OutputPass.md#class-outputpass)|Output pass|
|[Pass](./Class/Pass.md#class-pass)|Post-processing pass abstract base class|
|[PostProcessingShaders](./Class/PostProcessingShaders.md#class-postprocessingshaders)|后处理内部 shader 注册表。  各后处理 shader 的注册与使用（按效果族组织）。 取代此前从 ShaderLibs.get() 取后处理 shader 的方式。|
|[RenderPass](./Class/RenderPass.md#class-renderpass)|Scene renderers pass|
|[SSAARenderPass](./Class/SSAARenderPass.md#class-ssaarenderpass)|Supersampling antialiasing render pass|
|[SavePass](./Class/SavePass.md#class-savepass)|Save pass|
|[ScenePass](./Class/ScenePass.md#class-scenepass)|Base post-processing pass for 3D scenes|
|[ShaderPass](./Class/ShaderPass.md#class-shaderpass)|Generic shader pass|
|[TexturePass](./Class/TexturePass.md#class-texturepass)|Texture overlay pass|

### Variables & constants
|  Name   | Describe  |
|  ----  | ----  |
|[JITTER_VECTORS](./Variables%20&%20constants.md#let-jitter_vectors)|Jitter 向量表。 索引 = sampleLevel，值为该 sampleLevel 下所有 jitter 偏移量（整数，需 ×0.0625=1/16 映射到 [-0.5,0.5)）。|

