# Class
## class SceneDepthPrePass
```cj
public class SceneDepthPrePass <: PreProcessingPass
```
Scene linear-depth pre-pass

### func init\(\)
```cj
public init()
```
Constructs the scene depth pre-pass

### func onAttach\(PreProcessingPipeline\)
```cj
public override func onAttach(pipeline: PreProcessingPipeline): Unit
```
Attaches to a pipeline (for pre-pass view id allocation)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|pipeline|PreProcessingPipeline||

### func prepare\(ThreeRenderer,Scene,Camera,UInt16,Int64,Int64\)
```cj
public override func prepare(renderer: ThreeRenderer, scene: Scene, camera: Camera, viewId: UInt16, width: Int64, height: Int64): Unit
```
Renders scene linear depth for the given view and registers the output

Parameter: 

|Name|Type|Describe|
|---|---|---|
|renderer|ThreeRenderer||
|scene|Scene||
|camera|Camera||
|viewId|UInt16||
|width|Int64||
|height|Int64||

### func release\(\)
```cj
public override func release(): Bool
```
Releases all depth RTs/FBs and the geometry cache

Return: 

- Always true

### let PARAMS\_UNIFORM
```cj
public static let PARAMS_UNIFORM: String = "u_sceneDepthParams"
```
场景深度参数 uniform 名（x=near, y=far, z=flipY, w=0）。

### let SAMPLER\_NAME
```cj
public static let SAMPLER_NAME: String = "s_sceneDepth"
```
主 pass 采样场景深度使用的 sampler 名。

### let TEXTURE\_STAGE
```cj
public static let TEXTURE_STAGE: UInt8 = 11u8
```
场景深度纹理 stage（与内置 normalMap 共用，但只在自定义着色器 draw 绑定）。

