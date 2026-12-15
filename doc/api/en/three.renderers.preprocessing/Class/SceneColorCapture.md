# Class
## class SceneColorCapture
```cj
public class SceneColorCapture <: IReleasable
```
Opaque scene color capture

### func init\(ThreeRenderer\)
```cj
public init(renderer: ThreeRenderer)
```
Constructs and registers the scene color capture

Parameter: 

|Name|Type|Describe|
|---|---|---|
|renderer|ThreeRenderer|Renderer|

### func release\(\)
```cj
public func release(): Bool
```
Releases capture RTs and removes the renderer hook (idempotent)

Return: 

- Whether this call performed the release (false when already released)

### prop releasable: Bool
```cj
public prop releasable: Bool
```
Whether the capture is still releasable

### let PARAMS\_UNIFORM
```cj
public static let PARAMS_UNIFORM: String = "u_sceneColorParams"
```
场景颜色参数 uniform 名（x=flipY, y/z=0, w=1 表示有效）。

### let SAMPLER\_NAME
```cj
public static let SAMPLER_NAME: String = "s_sceneColor"
```
背景扭曲采样场景颜色使用的 sampler 名。

### let TEXTURE\_STAGE
```cj
public static let TEXTURE_STAGE: UInt8 = 10u8
```
场景颜色纹理 stage（仅自定义着色器 draw 绑定）。

