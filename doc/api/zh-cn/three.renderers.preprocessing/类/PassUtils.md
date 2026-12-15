# 类
## class PassUtils
```cj
public class PassUtils
```
pass 编组工具类（仅静态方法，无实例状态）

### func writeFloatsToBytes\(PtrArray<UInt8>,Array<Float64>,Int64\)
```cj
public static func writeFloatsToBytes(dst: PtrArray < UInt8 >, values: Array < Float64 >, count: Int64): Unit
```
把 Float64 数值数组按 Float32 写入 UInt8 上传缓冲（顶点缓冲区）

参数: 

|名称|类型|描述|
|---|---|---|
|dst|PtrArray<UInt8>|目标字节缓冲|
|values|Array<Float64>|源数值数组|
|count|Int64|写入元素个数|

### func writeFloats\(PtrArray<Float32>,Array<Float64>,Int64\)
```cj
public static func writeFloats(dst: PtrArray < Float32 >, values: Array < Float64 >, count: Int64): Unit
```
把 Float64 数值数组写成 Float32 到 PtrArray 上传缓冲

参数: 

|名称|类型|描述|
|---|---|---|
|dst|PtrArray<Float32>|目标缓冲|
|values|Array<Float64>|源数值数组|
|count|Int64|写入元素个数|

### func writeUInt16Bytes\(PtrArray<UInt8>,Array<UInt16>,Int64\)
```cj
public static func writeUInt16Bytes(dst: PtrArray < UInt8 >, values: Array < UInt16 >, count: Int64): Unit
```
把 UInt16 数组按小端字节写入 UInt8 上传缓冲（索引缓冲区）

参数: 

|名称|类型|描述|
|---|---|---|
|dst|PtrArray<UInt8>|目标字节缓冲|
|values|Array<UInt16>|索引数组|
|count|Int64|写入元素个数|

### func writeUInt8Bytes\(PtrArray<UInt8>,Array<UInt8>,Int64\)
```cj
public static func writeUInt8Bytes(dst: PtrArray < UInt8 >, values: Array < UInt8 >, count: Int64): Unit
```
把 UInt8 数组写入 UInt8 上传缓冲（纹理初始数据）

参数: 

|名称|类型|描述|
|---|---|---|
|dst|PtrArray<UInt8>|目标字节缓冲|
|values|Array<UInt8>|源字节数组|
|count|Int64|写入元素个数|

