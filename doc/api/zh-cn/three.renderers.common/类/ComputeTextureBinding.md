# 类
## class ComputeTextureBinding
```cj
public class ComputeTextureBinding
```
计算纹理绑定

### func init\(Int64,StorageTexture,GfxAccess\)
```cj
public init(slot: Int64, texture: StorageTexture, access!: GfxAccess = GfxAccess.Write)
```
构造计算纹理绑定

参数: 

|名称|类型|描述|
|---|---|---|
|slot|Int64|图像槽位texture 存储纹理access 访问模式，默认 Write（计算写入）|
|texture|StorageTexture||
|access|GfxAccess||

### var access
```cj
public var access: GfxAccess
```
访问模式（Write / ReadWrite / Read）

### var slot
```cj
public var slot: Int64
```
图像槽位（从 0 起，与存储缓冲同域）

### var texture
```cj
public var texture: StorageTexture
```
绑定的存储纹理

