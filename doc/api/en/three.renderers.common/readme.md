# Package three.renderers.common 

## API List

### Class
|  Name   | Describe  |
|  ----  | ----  |
|[Background](./Class/Background.md#class-background)|Scene background renderers class|
|[Binding](./Class/Binding.md#class-binding)|Single binding resource description, representing uniform buffer, sampler, or other resource bindings|
|[BlendMode](./Class/BlendMode.md#class-blendmode)|Blend mode description, defining color blending equation and factors|
|[BufferUtils](./Class/BufferUtils.md#class-bufferutils)|Buffer data type conversion utility class|
|[BundleGroup](./Class/BundleGroup.md#class-bundlegroup)|Render bundle group, used to package multiple render objects into render bundles|
|[CanvasTarget](./Class/CanvasTarget.md#class-canvastarget)|Canvas render target, describing canvas dimensions|
|[ChainMap](./Class/ChainMap.md#class-chainmap)|Chained key-value map, looking up keys across multiple DataMaps by priority|
|[ClippingContext](./Class/ClippingContext.md#class-clippingcontext)|Clipping plane context, managing a collection of local clipping planes|
|[ComputeBinding](./Class/ComputeBinding.md#class-computebinding)|Compute binding|
|[ComputeInfo](./Class/ComputeInfo.md#class-computeinfo)|Compute sub-statistics|
|[ComputePipeline](./Class/ComputePipeline.md#class-computepipeline)|Compute shader pipeline|
|[ComputeTexture3DBinding](./Class/ComputeTexture3DBinding.md#class-computetexture3dbinding)|Compute 3D texture binding|
|[ComputeTextureBinding](./Class/ComputeTextureBinding.md#class-computetexturebinding)|Compute texture binding|
|[Constants](./Class/Constants.md#class-constants)|renderers common constants definitions|
|[CubeRenderTarget](./Class/CubeRenderTarget.md#class-cuberendertarget)|Cube render target, used for cube map renderers|
|[DataMap](./Class/DataMap.md#class-datamap)|Generic key-value data mapping base class|
|[GfxBufferFlag](./Class/GfxBufferFlag.md#class-gfxbufferflag)|Vertex/index buffer creation flags|
|[GfxClearFlag](./Class/GfxClearFlag.md#class-gfxclearflag)|View clear flags|
|[GfxResetFlag](./Class/GfxResetFlag.md#class-gfxresetflag)|Device reset / presentation flags|
|[GfxSamplerFlag](./Class/GfxSamplerFlag.md#class-gfxsamplerflag)|Sampler flags at texture binding time|
|[GfxState](./Class/GfxState.md#class-gfxstate)|Draw state bits (depth test / write masks / blending / culling / primitive type / MSAA)|
|[GfxStencilFlag](./Class/GfxStencilFlag.md#class-gfxstencilflag)|Stencil state bits (composition of the fstencil/bstencil bitfields of setStencil)|
|[GfxTextureFlag](./Class/GfxTextureFlag.md#class-gfxtextureflag)|Texture creation flags (sampler bits merged into the low 32 bits)|
|[GfxUtils](./Class/GfxUtils.md#class-gfxutils)|gfx marshalling utilities (static methods only, no instance state)|
|[GpuVertexAttribute](./Class/GpuVertexAttribute.md#class-gpuvertexattribute)|GPU vertex stream attribute descriptor|
|[GpuVertexStream](./Class/GpuVertexStream.md#class-gpuvertexstream)|GPU vertex stream descriptor|
|[IndirectBuffer](./Class/IndirectBuffer.md#class-indirectbuffer)|GPU indirect draw buffer class|
|[IndirectStorageBufferAttribute](./Class/IndirectStorageBufferAttribute.md#class-indirectstoragebufferattribute)|Indirect storage buffer attribute marker class|
|[Info](./Class/Info.md#class-info)|renderers statistics|
|[InspectorBase](./Class/InspectorBase.md#class-inspectorbase)|Debug inspector base class|
|[Lighting](./Class/Lighting.md#class-lighting)|Lighting information aggregation class|
|[MemoryInfo](./Class/MemoryInfo.md#class-memoryinfo)|Memory sub-statistics|
|[Pipeline](./Class/Pipeline.md#class-pipeline)|Pipeline base class|
|[RenderBundles](./Class/RenderBundles.md#class-renderbundles)|Render bundles collection manager|
|[RenderContext](./Class/RenderContext.md#class-rendercontext)|Render context|
|[RenderContexts](./Class/RenderContexts.md#class-rendercontexts)|Render context cache manager|
|[RenderInfo](./Class/RenderInfo.md#class-renderinfo)|Render sub-statistics|
|[RenderItem](./Class/RenderItem.md#class-renderitem)|A single render item in the render list|
|[RenderList](./Class/RenderList.md#class-renderlist)|Render list|
|[RenderLists](./Class/RenderLists.md#class-renderlists)|Render list cache manager|
|[RenderObject](./Class/RenderObject.md#class-renderobject)|Render object|
|[RenderObjects](./Class/RenderObjects.md#class-renderobjects)|Render object cache manager|
|[RendererInitOptions](./Class/RendererInitOptions.md#class-rendererinitoptions)|Renderer startup configuration|
|[Renderer](./Class/Renderer.md#class-renderer)|Abstract base class for the renderer|
|[SampledTexture](./Class/SampledTexture.md#class-sampledtexture)|Sampled texture class, associating a texture with sampler parameters|
|[Sampler](./Class/Sampler.md#class-sampler)|Texture sampler class|
|[SceneCullIndex](./Class/SceneCullIndex.md#class-scenecullindex)|Scene spatial index|
|[SceneMeshCache](./Class/SceneMeshCache.md#class-scenemeshcache)|Frame-level scene mesh cache|
|[Storage3DTexture](./Class/Storage3DTexture.md#class-storage3dtexture)|Storage 3D texture class|
|[StorageBufferAttribute](./Class/StorageBufferAttribute.md#class-storagebufferattribute)|Storage buffer attribute class|
|[StorageBuffer](./Class/StorageBuffer.md#class-storagebuffer)|Storage buffer class|
|[StorageInstancedBufferAttribute](./Class/StorageInstancedBufferAttribute.md#class-storageinstancedbufferattribute)|Storage instanced buffer attribute class|
|[StorageTexture](./Class/StorageTexture.md#class-storagetexture)|Storage texture class|
|[UniformsUtils](./Class/UniformsUtils.md#class-uniformsutils)|Uniform utility functions|
|[XRRenderTarget](./Class/XRRenderTarget.md#class-xrrendertarget)|XR render target class|

### Interface
|  Name   | Describe  |
|  ----  | ----  |
|[IGpuVertexStream](./Interface/IGpuVertexStream.md#interface-igpuvertexstream)|GPU vertex stream interface: per-instance data is written by a compute shader into a GPU buffer and bound as the instance data stream at draw time|
|[IIndirectBuffer](./Interface/IIndirectBuffer.md#interface-iindirectbuffer)|GPU indirect draw buffer interface: draw arguments (index count, instance count, etc.) are written by a compute shader|
|[IRenderBackend](./Interface/IRenderBackend.md#interface-irenderbackend)||
|[IRenderContext](./Interface/IRenderContext.md#interface-irendercontext)|Render context interface, providing view/viewport/clear color/framebuffer query methods|
|[IRenderObject](./Interface/IRenderObject.md#interface-irenderobject)|Render object interface, providing matrix/geometry/material/object ID query methods|
|[IShaderProgram](./Interface/IShaderProgram.md#interface-ishaderprogram)|Shader program interface: shaderobject parameter type for Material.onBeforeCompile callback, also held / compiled / handle-accessed by post-processing passes|

### Struct
|  Name   | Describe  |
|  ----  | ----  |
|[GfxAttachmentDesc](./Struct/GfxAttachmentDesc.md#struct-gfxattachmentdesc)|Frame buffer attachment descriptor|
|[GfxAttributeDesc](./Struct/GfxAttributeDesc.md#struct-gfxattributedesc)|Vertex layout attribute descriptor|
|[GfxCapsSummary](./Struct/GfxCapsSummary.md#struct-gfxcapssummary)|Device capability summary|
|[GfxDynamicIndexBufferHandle](./Struct/GfxDynamicIndexBufferHandle.md#struct-gfxdynamicindexbufferhandle)|Dynamic index buffer handle|
|[GfxDynamicVertexBufferHandle](./Struct/GfxDynamicVertexBufferHandle.md#struct-gfxdynamicvertexbufferhandle)|Dynamic vertex buffer handle|
|[GfxFrameBufferHandle](./Struct/GfxFrameBufferHandle.md#struct-gfxframebufferhandle)|Frame buffer handle|
|[GfxIndexBufferHandle](./Struct/GfxIndexBufferHandle.md#struct-gfxindexbufferhandle)|Static index buffer handle|
|[GfxIndirectBufferHandle](./Struct/GfxIndirectBufferHandle.md#struct-gfxindirectbufferhandle)|Indirect buffer handle|
|[GfxOcclusionQueryHandle](./Struct/GfxOcclusionQueryHandle.md#struct-gfxocclusionqueryhandle)|Occlusion query handle|
|[GfxProgramHandle](./Struct/GfxProgramHandle.md#struct-gfxprogramhandle)|Shader program handle (linked vertex + fragment shader)|
|[GfxShaderHandle](./Struct/GfxShaderHandle.md#struct-gfxshaderhandle)|Shader handle|
|[GfxStatsSummary](./Struct/GfxStatsSummary.md#struct-gfxstatssummary)|Frame statistics summary|
|[GfxTextureHandle](./Struct/GfxTextureHandle.md#struct-gfxtexturehandle)|Texture handle|
|[GfxUniformDesc](./Struct/GfxUniformDesc.md#struct-gfxuniformdesc)|Uniform reflection info|
|[GfxUniformHandle](./Struct/GfxUniformHandle.md#struct-gfxuniformhandle)|Uniform handle|
|[GfxVertexBufferHandle](./Struct/GfxVertexBufferHandle.md#struct-gfxvertexbufferhandle)|Static vertex buffer handle|
|[GfxVertexLayoutHandle](./Struct/GfxVertexLayoutHandle.md#struct-gfxvertexlayouthandle)|Vertex layout handle|

### Enum
|  Name   | Describe  |
|  ----  | ----  |
|[GfxAccess](./Enum/GfxAccess.md#enum-gfxaccess)|Compute resource access mode|
|[GfxAttribType](./Enum/GfxAttribType.md#enum-gfxattribtype)|Vertex attribute storage type|
|[GfxAttrib](./Enum/GfxAttrib.md#enum-gfxattrib)|Vertex attribute semantic slot|
|[GfxBackbufferRatio](./Enum/GfxBackbufferRatio.md#enum-gfxbackbufferratio)|Backbuffer ratio|
|[GfxRendererType](./Enum/GfxRendererType.md#enum-gfxrenderertype)|Render backend type|
|[GfxTextureFormat](./Enum/GfxTextureFormat.md#enum-gfxtextureformat)|Texture pixel format|
|[GfxUniformType](./Enum/GfxUniformType.md#enum-gfxuniformtype)|Uniform data type|
|[GfxViewMode](./Enum/GfxViewMode.md#enum-gfxviewmode)|View render sorting mode|

