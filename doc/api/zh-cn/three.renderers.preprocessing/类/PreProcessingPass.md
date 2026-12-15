# 类
## class PreProcessingPass
```cj
public open class PreProcessingPass <: IReleasable
```
预处理 pass 抽象基类

### func assignViewId\(UInt16\)
```cj
public func assignViewId(id: UInt16): Unit
```
记录本 pass 独占的 view id

参数: 

|名称|类型|描述|
|---|---|---|
|id|UInt16|view id|

### func init\(String\)
```cj
public init(passName!: String = "")
```
构造预处理 pass

参数: 

|名称|类型|描述|
|---|---|---|
|passName|String|名称（调试/日志用）|

### func onAttach\(PreProcessingPipeline\)
```cj
public open func onAttach(pipeline: PreProcessingPipeline): Unit
```
挂载到 pipeline 时的钩子

参数: 

|名称|类型|描述|
|---|---|---|
|pipeline|PreProcessingPipeline|所属 pipeline|

### func prepare\(ThreeRenderer,Scene,Camera,UInt16,Int64,Int64\)
```cj
public open func prepare(renderer: ThreeRenderer, scene: Scene, camera: Camera, viewId: UInt16, width: Int64, height: Int64): Unit
```
在指定主视的主 pass 之前执行

参数: 

|名称|类型|描述|
|---|---|---|
|renderer|ThreeRenderer|渲染器|
|scene|Scene|场景|
|camera|Camera|该主视相机（ArrayCamera 时为单眼相机）|
|viewId|UInt16|该主视 viewId（预 pass 产物的绑定键）|
|width|Int64|该主视视口宽（像素）|
|height|Int64|该主视视口高（像素）|

### func release\(\)
```cj
public open func release(): Bool
```
释放 pass 持有的 GPU 资源

返回: 

- 固定返回 true

### func setSize\(Int64,Int64\)
```cj
public open func setSize(width: Int64, height: Int64): Unit
```
通知 pass 视口尺寸变化

参数: 

|名称|类型|描述|
|---|---|---|
|width|Int64|宽（像素）|
|height|Int64|高（像素）|

### func viewId\(\)
```cj
public func viewId(): Option < UInt16 >
```
本 pass 独占的 view id（未分配为 None）

返回: 

- view id

### var enabled
```cj
public var enabled: Bool = true
```
是否参与本帧执行，默认 true

### let passName
```cj
public let passName: String
```
pass 名称（调试/日志用）

