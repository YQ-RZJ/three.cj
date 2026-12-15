# 类
## class PreProcessingPipeline
```cj
public class PreProcessingPipeline <: IReleasable
```
预处理 pass 链调度器

### func addPass\(PreProcessingPass\)
```cj
public func addPass(pass: PreProcessingPass): Unit
```
注册一个预 pass

参数: 

|名称|类型|描述|
|---|---|---|
|pass|PreProcessingPass|预 pass|

### func allocViewId\(\)
```cj
public func allocViewId(): UInt16
```
分配一个预 pass 专用 view id

返回: 

- view id

### func init\(ThreeRenderer\)
```cj
public init(renderer: ThreeRenderer)
```
构造预处理 pipeline，并把调度闭包注入渲染器

参数: 

|名称|类型|描述|
|---|---|---|
|renderer|ThreeRenderer|渲染器|

### func release\(\)
```cj
public func release(): Bool
```
释放 pipeline：清除渲染器钩子并释放所有 pass

返回: 

- 固定返回 true

### func setSize\(Int64,Int64\)
```cj
public func setSize(width: Int64, height: Int64): Unit
```
通知所有 pass 视口尺寸变化

参数: 

|名称|类型|描述|
|---|---|---|
|width|Int64|宽（像素）|
|height|Int64|高（像素）|

### var passes
```cj
public var passes: ArrayList < PreProcessingPass >= ArrayList < PreProcessingPass >()
```
pass 链（有序）

### let renderer
```cj
public let renderer: ThreeRenderer
```
渲染器引用

