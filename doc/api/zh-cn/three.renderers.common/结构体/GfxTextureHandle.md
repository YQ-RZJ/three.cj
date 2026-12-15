# 结构体
## struct GfxTextureHandle
```cj
public struct GfxTextureHandle <: Equatable < GfxTextureHandle >
```
纹理句柄

### func \!=\(GfxTextureHandle\)
```cj
public operator func !=(other: GfxTextureHandle): Bool
```


参数: 

|名称|类型|描述|
|---|---|---|
|other|GfxTextureHandle||

### func ==\(GfxTextureHandle\)
```cj
public operator func ==(other: GfxTextureHandle): Bool
```


参数: 

|名称|类型|描述|
|---|---|---|
|other|GfxTextureHandle||

### func fromIdx\(UInt16\)
```cj
public static func fromIdx(idx: UInt16): GfxTextureHandle
```
由资源索引重建句柄（跨模块 pass 经 handleIdx() 往返的公开通道）

参数: 

|名称|类型|描述|
|---|---|---|
|idx|UInt16||

### prop idx: UInt16
```cj
public prop idx: UInt16
```
资源索引（只读；跨模块 pass 的公开读取通道）

### prop isValid: Bool
```cj
public prop isValid: Bool
```
是否为有效句柄

### let INVALID
```cj
public static let INVALID = GfxTextureHandle(0xFFFFu16)
```
无效句柄常量

