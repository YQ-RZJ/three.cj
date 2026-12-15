# 类
## class Storage3DTexture
```cj
public open class Storage3DTexture <: Texture & IReleasable
```
3D 存储纹理类

### func init\(Int64,Int64,Int64,GfxTextureFormat,Int64,Int64\)
```cj
public init(width: Int64, height: Int64, depth: Int64, format!: GfxTextureFormat = GfxTextureFormat.RGBA32F, wrap!: Int64 = ClampToEdgeWrapping, filter!: Int64 = NearestFilter)
```
构造 3D 存储纹理

参数: 

|名称|类型|描述|
|---|---|---|
|width|Int64|纹理宽度（texel 数）height 纹理高度（texel 数）depth 纹理厚度（texel 数，最小 1）format GPU 纹理格式，默认 RGBA32F（每 texel 16 字节，适配 float4 数据）wrap UVW 环绕模式，默认 ClampToEdgeWrapping（体积数据不允许跨边界回绕）filter 采样过滤，默认 NearestFilter（精确取 texel，避免插值污染数据）|
|height|Int64||
|depth|Int64||
|format|GfxTextureFormat||
|wrap|Int64||
|filter|Int64||

### func release\(\)
```cj
public override func release(): Bool
```
释放 GPU 纹理并清空本地缓存（幂等）

返回: 

- 本次调用真正执行了释放返回 true；重复调用返回 false

### prop gpuHandle: GfxTextureHandle
```cj
public prop gpuHandle: GfxTextureHandle
```
后端 GPU 纹理句柄（未创建或已释放时为 INVALID）

### prop releasable: Bool
```cj
public override prop releasable: Bool
```
是否仍持有可释放资源

### let gfxFormat
```cj
public let gfxFormat: GfxTextureFormat
```
GPU 纹理格式（与计算着色器的图像格式一致）

### let volumeDepth
```cj
public let volumeDepth: Int64
```
卷厚度（texel 数），等价于 `this.depth`

