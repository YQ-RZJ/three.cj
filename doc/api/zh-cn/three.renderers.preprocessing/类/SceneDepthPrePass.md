# 类
## class SceneDepthPrePass
```cj
public class SceneDepthPrePass <: PreProcessingPass
```
场景线性深度预 pass

### func init\(\)
```cj
public init()
```
构造场景深度预 pass

### func onAttach\(PreProcessingPipeline\)
```cj
public override func onAttach(pipeline: PreProcessingPipeline): Unit
```
挂载到 pipeline（用于分配预 pass view id）

参数: 

|名称|类型|描述|
|---|---|---|
|pipeline|PreProcessingPipeline||

### func prepare\(ThreeRenderer,Scene,Camera,UInt16,Int64,Int64\)
```cj
public override func prepare(renderer: ThreeRenderer, scene: Scene, camera: Camera, viewId: UInt16, width: Int64, height: Int64): Unit
```
在指定主视主 pass 前渲染场景线性深度并登记产物

参数: 

|名称|类型|描述|
|---|---|---|
|renderer|ThreeRenderer|渲染器|
|scene|Scene|场景|
|camera|Camera|该主视相机|
|viewId|UInt16|该主视 viewId|
|width|Int64|该主视视口宽（像素）|
|height|Int64|该主视视口高（像素）|

### func release\(\)
```cj
public override func release(): Bool
```
释放所有深度 RT/FB 与几何缓存

返回: 

- 固定返回 true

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

