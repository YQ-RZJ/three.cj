# 类
## class IndirectBuffer
```cj
public open class IndirectBuffer <: IReleasable & IIndirectBuffer
```
GPU 间接绘制缓冲类

### func init\(Int64\)
```cj
public init(drawCount!: Int64 = 1)
```
构造间接绘制缓冲

参数: 

|名称|类型|描述|
|---|---|---|
|drawCount|Int64|缓冲承载的 draw 参数条目数，默认 1（小于 1 时按 1 处理）|

### func release\(\)
```cj
public func release(): Bool
```
释放 GPU 句柄并清空本地缓存（幂等）

返回: 

- 本次调用真正执行了释放返回 true；重复调用返回 false

### prop drawCount: Int64
```cj
public prop drawCount: Int64
```
缓冲承载的 draw 参数条目数

### prop gpuHandle: GfxIndirectBufferHandle
```cj
public prop gpuHandle: GfxIndirectBufferHandle
```
后端 GPU 句柄（未创建或已释放时为 INVALID）

### prop releasable: Bool
```cj
public prop releasable: Bool
```
是否仍持有可释放资源

