# Class
## class ComputeTexture3DBinding
```cj
public class ComputeTexture3DBinding
```
Compute 3D texture binding

### func init\(Int64,Storage3DTexture,GfxAccess\)
```cj
public init(slot: Int64, texture: Storage3DTexture, access!: GfxAccess = GfxAccess.Write)
```
Constructs a compute 3D texture binding

Parameter: 

|Name|Type|Describe|
|---|---|---|
|slot|Int64|Image slottexture 3D storage textureaccess Access mode, defaults to Write (compute writes)|
|texture|Storage3DTexture||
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
Image slot (starting at 0, same domain as storage buffers and 2D images)

### var texture
```cj
public var texture: Storage3DTexture
```
Bound 3D storage texture

