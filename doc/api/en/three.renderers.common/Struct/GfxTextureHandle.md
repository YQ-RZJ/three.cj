# Struct
## struct GfxTextureHandle
```cj
public struct GfxTextureHandle <: Equatable < GfxTextureHandle >
```
Texture handle

### func \!=\(GfxTextureHandle\)
```cj
public operator func !=(other: GfxTextureHandle): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|other|GfxTextureHandle||

### func ==\(GfxTextureHandle\)
```cj
public operator func ==(other: GfxTextureHandle): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|other|GfxTextureHandle||

### func fromIdx\(UInt16\)
```cj
public static func fromIdx(idx: UInt16): GfxTextureHandle
```
Rebuilds a handle from a resource index (the public channel for cross-module
passes round-tripping via handleIdx())

Parameter: 

|Name|Type|Describe|
|---|---|---|
|idx|UInt16||

### prop idx: UInt16
```cj
public prop idx: UInt16
```
Resource index (read-only; public channel for cross-module passes)

### prop isValid: Bool
```cj
public prop isValid: Bool
```
Whether this handle is valid

### let INVALID
```cj
public static let INVALID = GfxTextureHandle(0xFFFFu16)
```
The invalid-handle constant

