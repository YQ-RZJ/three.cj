# Class
## class GpuVertexAttribute
```cj
public class GpuVertexAttribute
```
GPU vertex stream attribute descriptor

### func init\(Int64,Int64\)
```cj
public init(floatCount!: Int64 = 4, semanticIndex!: Int64 = 0)
```
Constructs an attribute descriptor

Parameter: 

|Name|Type|Describe|
|---|---|---|
|floatCount|Int64|Component count (1..4)semanticIndex Instance data slot index (0-based)|
|semanticIndex|Int64||

### var floatCount
```cj
public var floatCount: Int64
```
Component count (1..4)

### var semanticIndex
```cj
public var semanticIndex: Int64
```
Instance data slot index (0-based)

