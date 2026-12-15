# 类
## class ComputeTexture3DBinding
```cj
public class ComputeTexture3DBinding
```
3D 计算纹理绑定

### func init\(Int64,Storage3DTexture,GfxAccess\)
```cj
public init(slot: Int64, texture: Storage3DTexture, access!: GfxAccess = GfxAccess.Write)
```
构造 3D 计算纹理绑定

参数: 

|名称|类型|描述|
|---|---|---|
|slot|Int64|图像槽位texture 3D 存储纹理access 访问模式，默认 Write（计算写入）|
|texture|Storage3DTexture||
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
图像槽位（从 0 起，与存储缓冲/2D 图像同域）

### var texture
```cj
public var texture: Storage3DTexture
```
绑定的 3D 存储纹理

