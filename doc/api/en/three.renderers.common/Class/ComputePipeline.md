# Class
## class ComputePipeline
```cj
public open class ComputePipeline <: Pipeline
```
Compute shader pipeline

### func dispatchGroups\(Int64\)
```cj
public func dispatchGroups(count: Int64):(Int64, Int64, Int64)
```
Converts an element count into dispatch group counts (rounded up by the workgroup size)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|count|Int64|Total number of elements|

Return: 

- (groups X, groups Y, groups Z), each at least 1

### func init\(\)
```cj
public init()
```
Constructs a default compute pipeline

### func setShader\(String,Array<String>\)
```cj
public func setShader(code: String, defines!: Array < String >= Array < String >()): Unit
```
Sets the compute shader source and compile defines

Parameter: 

|Name|Type|Describe|
|---|---|---|
|code|String|Compute shader sourcedefines Compile define array, default empty|
|defines|Array<String>||

### var computeShader
```cj
public var computeShader: String
```
Compute shader code

### var defines
```cj
public var defines: Array < String >
```
Compile-time defines (e.g. "USE_FOO=1", part of the shader compile cache key)

### var workgroupX
```cj
public var workgroupX: Int64
```
Workgroup X size (for dispatch group conversion, default 64)

### var workgroupY
```cj
public var workgroupY: Int64
```
Workgroup Y size (default 1)

### var workgroupZ
```cj
public var workgroupZ: Int64
```
Workgroup Z size (default 1)

