# Interface
## interface IIndirectBuffer
```cj
public interface IIndirectBuffer
```
GPU indirect draw buffer interface: draw arguments (index count, instance
count, etc.) are written by a compute shader

### prop drawCount: Int64
```cj
prop drawCount: Int64
```
Number of draw argument entries the buffer carries (one entry per backend
indirect draw stride)

### prop gpuHandle: GfxIndirectBufferHandle
```cj
prop gpuHandle: GfxIndirectBufferHandle
```
Backend GPU handle (submitted via submitIndirect at draw time)

