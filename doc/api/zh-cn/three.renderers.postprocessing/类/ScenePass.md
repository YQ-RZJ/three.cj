# 类
## class ScenePass
```cj
public open class ScenePass <: Pass
```
基础 3D 场景后处理 pass 基类

### func init\(Scene,Camera\)
```cj
public init(scene: Scene, camera: Camera)
```
构造场景基础 pass

参数: 

|名称|类型|描述|
|---|---|---|
|scene|Scene|待渲染场景|
|camera|Camera|待渲染相机|

### func release\(\)
```cj
public open override func release(): Bool
```
释放基础 pass 持有的 GPU 资源

返回: 

- 固定返回 true

### func setSize\(Int64,Int64\)
```cj
public open override func setSize(width: Int64, height: Int64): Unit
```
记录内部 RT 尺寸

参数: 

|名称|类型|描述|
|---|---|---|
|width|Int64|宽（像素）|
|height|Int64|高（像素）|

### prop camera: Camera
```cj
public mut prop camera: Camera
```
待渲染相机

### prop renderHeight: Int64
```cj
public prop renderHeight: Int64
```
内部 RT 高（像素）

### prop renderWidth: Int64
```cj
public prop renderWidth: Int64
```
内部 RT 宽（像素）

### prop scene: Scene
```cj
public mut prop scene: Scene
```
待渲染场景

