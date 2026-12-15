# 接口
## interface IGpuVertexStream
```cj
public interface IGpuVertexStream
```
GPU 顶点流接口：每实例数据由计算着色器写入 GPU 缓冲，绘制时作为实例数据流绑定

### prop gpuBufferHandle: GfxVertexBufferHandle
```cj
prop gpuBufferHandle: GfxVertexBufferHandle
```
承载实例数据的 GPU 顶点缓冲句柄（由 StorageBuffer 提供）

### prop instanceCount: Int64
```cj
mut prop instanceCount: Int64
```
本帧实例数（可逐帧修改）

### prop stride: Int64
```cj
prop stride: Int64
```
每实例字节步长（16 的整数倍）

