# Class
## class SamplerBinding
```cj
public class SamplerBinding
```
Custom shader texture binding

### func init\(String,UInt8,Texture,Int64,Int64\)
```cj
public init(name: String, stage: UInt8, texture: Texture, wrapS: Int64, wrapT: Int64)
```
Creates a texture binding with explicit wrap modes

Parameter: 

|Name|Type|Describe|
|---|---|---|
|name|String|Sampler namestage Texture stagetexture Texture objectwrapS Horizontal wrap modewrapT Vertical wrap mode|
|stage|UInt8||
|texture|Texture||
|wrapS|Int64||
|wrapT|Int64||

### func init\(String,UInt8,Texture\)
```cj
public init(name: String, stage: UInt8, texture: Texture)
```
Creates one texture binding (Repeat wrapping by default)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|name|String|Sampler namestage Texture stagetexture Texture object|
|stage|UInt8||
|texture|Texture||

### let name
```cj
public let name: String
```
Sampler name declared in the shader

### let stage
```cj
public let stage: UInt8
```
bgfx texture stage (matches the second argument of the shader's SAMPLER2D)

### let texture
```cj
public let texture: Texture
```
Texture to bind

### let wrapS
```cj
public let wrapS: Int64
```
Horizontal wrap mode (`RepeatWrapping` / `ClampToEdgeWrapping` / `MirroredRepeatWrapping`)

### let wrapT
```cj
public let wrapT: Int64
```
Vertical wrap mode

