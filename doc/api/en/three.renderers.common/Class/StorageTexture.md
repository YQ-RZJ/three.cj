# Class
## class StorageTexture
```cj
public open class StorageTexture <: Texture & IReleasable
```
Storage texture class

### func init\(Int64,Int64,GfxTextureFormat,Int64,Int64\)
```cj
public init(width: Int64, height: Int64, format!: GfxTextureFormat = GfxTextureFormat.RGBA32F, wrap!: Int64 = ClampToEdgeWrapping, filter!: Int64 = NearestFilter)
```
Constructs a storage texture

Parameter: 

|Name|Type|Describe|
|---|---|---|
|width|Int64|Texture width in texelsheight Texture height in texelsformat GPU texture format, default RGBA32F (16 bytes per texel, for float4 data)wrap UV wrap mode, default ClampToEdgeWrapping (history data must not wrap)filter Sampling filter, default NearestFilter (exact texel fetch, no interpolation)|
|height|Int64||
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

