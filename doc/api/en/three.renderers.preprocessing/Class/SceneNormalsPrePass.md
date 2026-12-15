# Class
## class SceneNormalsPrePass
```cj
public class SceneNormalsPrePass <: PreProcessingPass
```
Scene normals pre-pass

### func init\(\)
```cj
public init()
```
Constructs the scene normals pre-pass

### func onAttach\(PreProcessingPipeline\)
```cj
public override func onAttach(pipeline: PreProcessingPipeline): Unit
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|pipeline|PreProcessingPipeline||

### func prepare\(ThreeRenderer,Scene,Camera,UInt16,Int64,Int64\)
```cj
public override func prepare(renderer: ThreeRenderer, scene: Scene, camera: Camera, viewId: UInt16, width: Int64, height: Int64): Unit
```
Renders scene normals for the given view and registers the output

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


### let SAMPLER\_NAME
```cj
public static let SAMPLER_NAME: String = "s_sceneNormals"
```
后处理复用该法线纹理时使用的 sampler 名。

### let TEXTURE\_STAGE
```cj
public static let TEXTURE_STAGE: UInt8 = 12u8
```
登记纹理 stage（仅自定义着色器 draw 绑定，不影响后处理直接按名查询）。

