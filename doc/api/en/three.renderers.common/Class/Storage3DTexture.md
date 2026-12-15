# Class
## class Storage3DTexture
```cj
public open class Storage3DTexture <: Texture & IReleasable
```
Storage 3D texture class

### func init\(Int64,Int64,Int64,GfxTextureFormat,Int64,Int64\)
```cj
public init(width: Int64, height: Int64, depth: Int64, format!: GfxTextureFormat = GfxTextureFormat.RGBA32F, wrap!: Int64 = ClampToEdgeWrapping, filter!: Int64 = NearestFilter)
```
Constructs a 3D storage texture

Parameter: 

|Name|Type|Describe|
|---|---|---|
|width|Int64|Texture width in texelsheight Texture height in texelsdepth Texture depth in texels (min 1)format GPU texture format, default RGBA32F (16 bytes per texel, for float4 data)wrap UVW wrap mode, default ClampToEdgeWrapping (volume data must not wrap)filter Sampling filter, default NearestFilter (exact texel fetch, no interpolation)|
|height|Int64||
|depth|Int64||
|format|GfxTextureFormat||
|wrap|Int64||
|filter|Int64||

### func release\(\)
```cj
public override func release(): Bool
```
Releases the GPU texture and clears the local cache (idempotent)

Return: 

- true if this call actually released; false on repeat calls

### prop gpuHandle: GfxTextureHandle
```cj
public prop gpuHandle: GfxTextureHandle
```
Backend GPU texture handle (INVALID before creation or after release)

### prop releasable: Bool
```cj
public override prop releasable: Bool
```
Whether resources are still held

### let gfxFormat
```cj
public let gfxFormat: GfxTextureFormat
```
GPU texture format (matches the image format in the compute shader)

### let volumeDepth
```cj
public let volumeDepth: Int64
```
Volume thickness in texels, equivalent to `this.depth`

