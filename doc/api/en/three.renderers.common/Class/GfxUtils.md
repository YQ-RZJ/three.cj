# Class
## class GfxUtils
```cj
public class GfxUtils
```
gfx marshalling utilities (static methods only, no instance state)

### func blendFunc\(UInt64,UInt64\)
```cj
public static func blendFunc(srcFactor: UInt64, dstFactor: UInt64): UInt64
```
Builds a GPU blend state value (pure function, no backend state)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|srcFactor|UInt64|Source factor (STATE_BLEND_* constant, already <<12)|
|dstFactor|UInt64|Destination factor (STATE_BLEND_* constant, already <<12)|

Return: 

- The complete blend state value

### func format\(UInt32\)
```cj
public static func format(v: UInt32): GfxTextureFormat
```
Backend texture-format value → Gfx texture format

Parameter: 

|Name|Type|Describe|
|---|---|---|
|v|UInt32|The backend format value|

Return: 

- The abstract texture-format enum (unknown values fall back to RGBA8)

