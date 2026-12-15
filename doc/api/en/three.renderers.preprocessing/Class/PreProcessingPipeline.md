# Class
## class PreProcessingPipeline
```cj
public class PreProcessingPipeline <: IReleasable
```
Pre-processing pass chain scheduler

### func addPass\(PreProcessingPass\)
```cj
public func addPass(pass: PreProcessingPass): Unit
```
Registers a pre-pass

Parameter: 

|Name|Type|Describe|
|---|---|---|
|pass|PreProcessingPass|Pre-pass|

### func allocViewId\(\)
```cj
public func allocViewId(): UInt16
```
Allocates a view id dedicated to a pre-pass

Return: 

- View id

### func init\(ThreeRenderer\)
```cj
public init(renderer: ThreeRenderer)
```
Constructs the pre-processing pipeline and injects its dispatch closure into the renderer

Parameter: 

|Name|Type|Describe|
|---|---|---|
|renderer|ThreeRenderer|Renderer|

### func release\(\)
```cj
public func release(): Bool
```
Releases the pipeline: clears the renderer hook and releases every pass

Return: 

- Always true

### func setSize\(Int64,Int64\)
```cj
public func setSize(width: Int64, height: Int64): Unit
```
Notifies all passes of a viewport size change

Parameter: 

|Name|Type|Describe|
|---|---|---|
|width|Int64|Width (pixels)|
|height|Int64|Height (pixels)|

### var passes
```cj
public var passes: ArrayList < PreProcessingPass >= ArrayList < PreProcessingPass >()
```
The pass chain (ordered)

### let renderer
```cj
public let renderer: ThreeRenderer
```
Renderer reference

