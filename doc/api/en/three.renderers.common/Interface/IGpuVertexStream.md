# Interface
## interface IGpuVertexStream
```cj
public interface IGpuVertexStream
```
GPU vertex stream interface: per-instance data is written by a compute
shader into a GPU buffer and bound as the instance data stream at draw time

### prop gpuBufferHandle: GfxVertexBufferHandle
```cj
prop gpuBufferHandle: GfxVertexBufferHandle
```
GPU vertex buffer handle carrying the instance data (provided by StorageBuffer)

### prop instanceCount: Int64
```cj
mut prop instanceCount: Int64
```
Instance count of the current frame (may change every frame)

### prop stride: Int64
```cj
prop stride: Int64
```
Per-instance byte stride (a multiple of 16)

