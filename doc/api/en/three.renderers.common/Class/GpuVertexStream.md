# Class
## class GpuVertexStream
```cj
public class GpuVertexStream <: IGpuVertexStream
```
GPU vertex stream descriptor

### func init\(StorageBuffer,Int64,Array<GpuVertexAttribute>,Int64\)
```cj
public init(buffer!: StorageBuffer, stride!: Int64 = 16, attributes!: Array < GpuVertexAttribute >=[], instanceCount!: Int64 = 0)
```
Constructs a GPU vertex stream

Parameter: 

|Name|Type|Describe|
|---|---|---|
|buffer|StorageBuffer|Storage buffer carrying the per-instance datastride Per-instance byte stride (a multiple of 16)attributes Attribute slot declarationsinstanceCount Instance count of the current frame, default 0 (0 means no draw this frame)|
|stride|Int64||
|attributes|Array<GpuVertexAttribute>||
|instanceCount|Int64||

### prop gpuBufferHandle: GfxVertexBufferHandle
```cj
public prop gpuBufferHandle: GfxVertexBufferHandle
```
GPU vertex buffer handle carrying the instance data (taken from the
storage buffer's current handle)

### prop instanceCount: Int64
```cj
public mut prop instanceCount: Int64
```
Instance count of the current frame (may change every frame; 0 means no draw this frame)

### prop stride: Int64
```cj
public prop stride: Int64
```
Per-instance byte stride (a multiple of 16)

### var attributes
```cj
public var attributes: Array < GpuVertexAttribute >
```
Attribute slot declarations (in declaration order)

### var buffer
```cj
public var buffer: StorageBuffer
```
Storage buffer carrying the per-instance data (GPU data written by compute)

