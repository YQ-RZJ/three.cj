# 类
## class GfxUtils
```cj
public class GfxUtils
```
gfx 编组工具类（仅静态方法，无实例状态）

### func blendFunc\(UInt64,UInt64\)
```cj
public static func blendFunc(srcFactor: UInt64, dstFactor: UInt64): UInt64
```
构建 GPU blend state 值（纯函数，无后端状态）

参数: 

|名称|类型|描述|
|---|---|---|
|srcFactor|UInt64|源因子（STATE_BLEND_* 常量，已 <<12）|
|dstFactor|UInt64|目标因子（STATE_BLEND_* 常量，已 <<12）|

返回: 

- 完整的 blend state 值

### func format\(UInt32\)
```cj
public static func format(v: UInt32): GfxTextureFormat
```
后端纹理格式数值 → Gfx 纹理格式（值域 = 引擎实际使用的格式成员）

参数: 

|名称|类型|描述|
|---|---|---|
|v|UInt32|后端格式数值|

返回: 

- 抽象层纹理格式枚举（未知值回退 RGBA8）

