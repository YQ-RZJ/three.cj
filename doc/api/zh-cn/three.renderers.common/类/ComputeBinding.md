# 类
## class ComputeBinding
```cj
public class ComputeBinding
```
计算绑定

### func init\(Int64,StorageBuffer\)
```cj
public init(slot: Int64, buffer: StorageBuffer)
```
构造计算绑定

参数: 

|名称|类型|描述|
|---|---|---|
|slot|Int64|存储缓冲槽位buffer 存储缓冲对象|
|buffer|StorageBuffer||

### var buffer
```cj
public var buffer: StorageBuffer
```
绑定的存储缓冲

### var slot
```cj
public var slot: Int64
```
存储缓冲槽位（从 0 起）

