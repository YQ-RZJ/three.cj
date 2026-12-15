# 类
## class StorageBuffer
```cj
public open class StorageBuffer <: IReleasable
```
存储缓冲类

### func init\(Array<UInt8>,Bool\)
```cj
public init(data!: Array < UInt8 >=[], readOnly!: Bool = false)
```
构造存储缓冲

参数: 

|名称|类型|描述|
|---|---|---|
|data|Array<UInt8>|初始字节数据readOnly 是否只读，默认 false（可被计算着色器读写）|
|readOnly|Bool||

### func markNeedsUpdate\(\)
```cj
public func markNeedsUpdate(): Unit
```
标记数据待上传（数据内容被就地修改后调用）

### func release\(\)
```cj
public func release(): Bool
```
释放 GPU 句柄并清空本地缓存（幂等）

返回: 

- 本次调用真正执行了释放返回 true；重复调用返回 false

### func setData\(Array<UInt8>\)
```cj
public func setData(bytes: Array < UInt8 >): Unit
```
更新 CPU 侧数据并标记待上传

参数: 

|名称|类型|描述|
|---|---|---|
|bytes|Array<UInt8>|新的字节数据|

### prop releasable: Bool
```cj
public prop releasable: Bool
```
是否仍持有可释放资源

### var byteSize
```cj
public var byteSize: Int64
```
字节大小

### var data
```cj
public var data: Array < UInt8 >
```
CPU 侧字节数据

### var needsUpdate
```cj
public var needsUpdate: Bool
```
数据待更新标记（置位后下一次 compute 绑定时重建 GPU 缓冲）

### var readOnly
```cj
public var readOnly: Bool
```
是否只读（只读缓冲以 COMPUTE_READ 创建，绑定访问为 Read）

