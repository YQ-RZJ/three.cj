# 类
## class GpuVertexStream
```cj
public class GpuVertexStream <: IGpuVertexStream
```
GPU 顶点流描述类

### func init\(StorageBuffer,Int64,Array<GpuVertexAttribute>,Int64\)
```cj
public init(buffer!: StorageBuffer, stride!: Int64 = 16, attributes!: Array < GpuVertexAttribute >=[], instanceCount!: Int64 = 0)
```
构造 GPU 顶点流

参数: 

|名称|类型|描述|
|---|---|---|
|buffer|StorageBuffer|承载每实例数据的存储缓冲stride 每实例字节步长（16 的整数倍）attributes 属性槽声明instanceCount 本帧实例数，默认 0（0 表示本帧不绘制）|
|stride|Int64||
|attributes|Array<GpuVertexAttribute>||
|instanceCount|Int64||

### prop gpuBufferHandle: GfxVertexBufferHandle
```cj
public prop gpuBufferHandle: GfxVertexBufferHandle
```
承载实例数据的 GPU 顶点缓冲句柄（取自存储缓冲当前句柄）

### prop instanceCount: Int64
```cj
public mut prop instanceCount: Int64
```
本帧实例数（可逐帧修改；0 表示本帧不绘制）

### prop stride: Int64
```cj
public prop stride: Int64
```
每实例字节步长（16 的整数倍）

### var attributes
```cj
public var attributes: Array < GpuVertexAttribute >
```
属性槽声明（按声明顺序）

### var buffer
```cj
public var buffer: StorageBuffer
```
承载每实例数据的存储缓冲（GPU 数据由 compute 写入）

