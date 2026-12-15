# Class
## class ComputeBinding
```cj
public class ComputeBinding
```
Compute binding

### func init\(Int64,StorageBuffer\)
```cj
public init(slot: Int64, buffer: StorageBuffer)
```
Constructs a compute binding

Parameter: 

|Name|Type|Describe|
|---|---|---|
|slot|Int64|Storage buffer slotbuffer Storage buffer object|
|buffer|StorageBuffer||

### var buffer
```cj
public var buffer: StorageBuffer
```
Bound storage buffer

### var slot
```cj
public var slot: Int64
```
Storage buffer slot (starting from 0)

