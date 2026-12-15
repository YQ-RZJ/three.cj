# 类
## class SceneColorCapture
```cj
public class SceneColorCapture <: IReleasable
```
不透明场景颜色捕获

### func init\(ThreeRenderer\)
```cj
public init(renderer: ThreeRenderer)
```
构造并注册场景颜色捕获

参数: 

|名称|类型|描述|
|---|---|---|
|renderer|ThreeRenderer|渲染器|

### func release\(\)
```cj
public func release(): Bool
```
释放捕获 RT 并移除渲染器钩子（幂等）

返回: 

- 本次是否执行了释放（重复调用返回 false）

### prop releasable: Bool
```cj
public prop releasable: Bool
```
当前是否仍可释放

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

