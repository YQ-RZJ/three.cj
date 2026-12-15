# Class
## class PreProcessingPass
```cj
public open class PreProcessingPass <: IReleasable
```
Pre-processing pass abstract base class

### func assignViewId\(UInt16\)
```cj
public func assignViewId(id: UInt16): Unit
```
Records the view id owned by this pass

Parameter: 

|Name|Type|Describe|
|---|---|---|
|id|UInt16|View id|

### func init\(String\)
```cj
public init(passName!: String = "")
```
Constructs a pre-processing pass

Parameter: 

|Name|Type|Describe|
|---|---|---|
|passName|String|Name (for debug/logging)|

### func onAttach\(PreProcessingPipeline\)
```cj
public open func onAttach(pipeline: PreProcessingPipeline): Unit
```
Hook called when attached to a pipeline

Parameter: 

|Name|Type|Describe|
|---|---|---|
|pipeline|PreProcessingPipeline|The owning pipeline|

### func prepare\(ThreeRenderer,Scene,Camera,UInt16,Int64,Int64\)
```cj
public open func prepare(renderer: ThreeRenderer, scene: Scene, camera: Camera, viewId: UInt16, width: Int64, height: Int64): Unit
```
Runs before the main pass of the given view

Parameter: 

|Name|Type|Describe|
|---|---|---|
|renderer|ThreeRenderer|Renderer|
|scene|Scene|Scene|
|camera|Camera|Camera of this view (per-eye camera for ArrayCamera)|
|viewId|UInt16|View id of this main view (binding key for the pass output)|
|width|Int64|Viewport width of this view (pixels)|
|height|Int64|Viewport height of this view (pixels)|

### func release\(\)
```cj
public open func release(): Bool
```
Releases GPU resources held by the pass

Return: 

- Always true

### func setSize\(Int64,Int64\)
```cj
public open func setSize(width: Int64, height: Int64): Unit
```
Notifies the pass of a viewport size change

Parameter: 

|Name|Type|Describe|
|---|---|---|
|width|Int64|Width (pixels)|
|height|Int64|Height (pixels)|

### func viewId\(\)
```cj
public func viewId(): Option < UInt16 >
```
The view id owned by this pass (None when unassigned)

Return: 

- View id

### var enabled
```cj
public var enabled: Bool = true
```
Whether the pass participates this frame; default true

### let passName
```cj
public let passName: String
```
Pass name (for debug/logging)

