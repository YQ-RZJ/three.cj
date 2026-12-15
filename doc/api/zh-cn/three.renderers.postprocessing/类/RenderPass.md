# 类
## class RenderPass
```cj
public class RenderPass <: Pass
```
场景渲染 pass

### func init\(Scene,Camera\)
```cj
public init(scene: Scene, camera: Camera)
```
构造 RenderPass

参数: 

|名称|类型|描述|
|---|---|---|
|scene|Scene|场景|
|camera|Camera|相机|

### func render\(ThreeRenderer,GfxFrameBufferHandle,GfxFrameBufferHandle,Float64\)
```cj
public override func render(renderer: ThreeRenderer, writeBuffer: GfxFrameBufferHandle, readBuffer: GfxFrameBufferHandle, deltaTime: Float64): Unit
```
渲染场景到 readBuffer

参数: 

|名称|类型|描述|
|---|---|---|
|renderer|ThreeRenderer|渲染器|
|writeBuffer|GfxFrameBufferHandle|写 buffer（本 pass 不用）|
|readBuffer|GfxFrameBufferHandle|读 buffer（本 pass 的渲染目标）|
|deltaTime|Float64|帧间隔|

### func setSize\(Int64,Int64\)
```cj
public override func setSize(width: Int64, height: Int64): Unit
```
尺寸变化：记录与 readBuffer 匹配的离屏视口

参数: 

|名称|类型|描述|
|---|---|---|
|width|Int64|目标宽（像素）|
|height|Int64|目标高（像素）|

### let camera
```cj
public let camera: Camera
```
待渲染相机

### var clearAlpha
```cj
public var clearAlpha: Option < Float64 >= None
```
clear alpha（可选）

### var clearColor
```cj
public var clearColor: Option < UInt32 >= None
```
clear color（可选）

### var clearDepth
```cj
public var clearDepth: Bool = false
```
是否清深度

### var overrideMaterial
```cj
public var overrideMaterial: Option < Material >= Option < Material >.None
```
override material（可选）

### let scene
```cj
public let scene: Scene
```
待渲染场景

