# 类
## class GpuVertexAttribute
```cj
public class GpuVertexAttribute
```
GPU 顶点流属性描述

### func init\(Int64,Int64\)
```cj
public init(floatCount!: Int64 = 4, semanticIndex!: Int64 = 0)
```
构造属性描述

参数: 

|名称|类型|描述|
|---|---|---|
|floatCount|Int64|分量数（1..4）semanticIndex 实例数据槽索引（从 0 开始）|
|semanticIndex|Int64||

### var floatCount
```cj
public var floatCount: Int64
```
分量数（1..4）

### var semanticIndex
```cj
public var semanticIndex: Int64
```
实例数据槽索引（从 0 开始）

