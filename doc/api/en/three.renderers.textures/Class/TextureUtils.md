# Class
## class TextureUtils
```cj
public class TextureUtils
```
Texture utilities class

### func collectMipLevelBytes\(Texture\)
```cj
public static func collectMipLevelBytes(texture: Texture): ArrayList < Array < UInt8 >>
```
Collect the mip-level bytes of a texture (base level + manual mip chain)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|texture|Texture|Target texture|

Return: 

- Level bytes ordered from base to smallest level

### func concatMipLevelBytes\(ArrayList<Array<UInt8>>,Int64\)
```cj
public static func concatMipLevelBytes(levels: ArrayList < Array < UInt8 >>, count: Int64): Array < UInt8 >
```
Concatenate the first count mip levels in order

Parameter: 

|Name|Type|Describe|
|---|---|---|
|levels|ArrayList<Array<UInt8>>|Level bytes (base level first)count Number of levels to concatenate|
|count|Int64||

Return: 

- Concatenated contiguous bytes

### func contain\(Texture,Float64\)
```cj
public static func contain(texture: Texture, aspect: Float64): Texture
```
Scale texture in contain mode: fill surface as large as possible without cropping/stretching

Parameter: 

|Name|Type|Describe|
|---|---|---|
|texture|Texture|Target textureaspect Target surface aspect ratio|
|aspect|Float64||

Return: 

- Modified texture

### func cover\(Texture,Float64\)
```cj
public static func cover(texture: Texture, aspect: Float64): Texture
```
Scale texture in cover mode

Parameter: 

|Name|Type|Describe|
|---|---|---|
|texture|Texture|Target textureaspect Target surface aspect ratio|
|aspect|Float64||

Return: 

- Modified texture

### func fill\(Texture\)
```cj
public static func fill(texture: Texture): Texture
```
Reset texture to default transform

Parameter: 

|Name|Type|Describe|
|---|---|---|
|texture|Texture|Target texture|

Return: 

- Modified texture

### func fullMipChainLength\(Int64,Int64\)
```cj
public static func fullMipChainLength(width: Int64, height: Int64): Int64
```
Compute the level count of a full mip chain

Parameter: 

|Name|Type|Describe|
|---|---|---|
|width|Int64|Texture widthheight Texture height|
|height|Int64||

Return: 

- Full mip chain level count (1 when dimensions are invalid)

### func getByteLength\(Int64,Int64,Int64,Int64\)
```cj
public static func getByteLength(width: Int64, height: Int64, format: Int64, `type`: Int64): Int64
```
Estimate texture byte length for given dimensions, format, and type

Parameter: 

|Name|Type|Describe|
|---|---|---|
|width|Int64|Texture widthheight Texture heightformat Texture formattype Texture type|
|height|Int64||
|format|Int64||
|`type`|Int64||

Return: 

- Byte length

