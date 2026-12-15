# Class
## class ComputeTextureBinding
```cj
public class ComputeTextureBinding
```
Compute texture binding

### func init\(Int64,StorageTexture,GfxAccess\)
```cj
public init(slot: Int64, texture: StorageTexture, access!: GfxAccess = GfxAccess.Write)
```
Constructs a compute texture binding

Parameter: 

|Name|Type|Describe|
|---|---|---|
|slot|Int64|Image slottexture Storage textureaccess Access mode, defaults to Write (compute writes)|
|texture|StorageTexture||
|access|GfxAccess||

### var access
```cj
public var access: GfxAccess
```
Access mode (Write / ReadWrite / Read)

### var slot
```cj
public var slot: Int64
```
Image slot (starting at 0, same domain as storage buffers)

### var texture
```cj
public var texture: StorageTexture
```
Bound storage texture

