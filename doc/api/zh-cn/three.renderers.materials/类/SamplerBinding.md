# 类
## class SamplerBinding
```cj
public class SamplerBinding
```
自定义着色器纹理绑定

### func init\(String,UInt8,Texture,Int64,Int64\)
```cj
public init(name: String, stage: UInt8, texture: Texture, wrapS: Int64, wrapT: Int64)
```
构造一条带环绕模式的纹理绑定

参数: 

|名称|类型|描述|
|---|---|---|
|name|String|sampler 名称stage 纹理 stagetexture 纹理对象wrapS 水平环绕模式wrapT 垂直环绕模式|
|stage|UInt8||
|texture|Texture||
|wrapS|Int64||
|wrapT|Int64||

### func init\(String,UInt8,Texture\)
```cj
public init(name: String, stage: UInt8, texture: Texture)
```
构造一条纹理绑定（默认 Repeat 环绕）

参数: 

|名称|类型|描述|
|---|---|---|
|name|String|sampler 名称stage 纹理 stagetexture 纹理对象|
|stage|UInt8||
|texture|Texture||

### let name
```cj
public let name: String
```
着色器中声明的 sampler 名称

### let stage
```cj
public let stage: UInt8
```
bgfx 纹理 stage（与着色器 SAMPLER2D 的第二参数一致）

### let texture
```cj
public let texture: Texture
```
待绑定的纹理

### let wrapS
```cj
public let wrapS: Int64
```
水平环绕模式（`RepeatWrapping` / `ClampToEdgeWrapping` / `MirroredRepeatWrapping`）

### let wrapT
```cj
public let wrapT: Int64
```
垂直环绕模式

