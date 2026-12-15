# 类
## class GltfImportAdapter
```cj
public class GltfImportAdapter
```
glTF → 离线骨骼/动画数据适配器（全部为静态方法）

### func buildRawAnimation\(GltfAnimationData,GltfSkinData,Array<Any>,Array<Any>,ArrayList<Array<UInt8>>,?RawSkeleton\)
```cj
public static func buildRawAnimation(animData: GltfAnimationData, skinData: GltfSkinData, accessors: Array < Any >, bufferViews: Array < Any >, loadedBuffers: ArrayList < Array < UInt8 >>, rawSkeleton!:?RawSkeleton = None): RawAnimation
```
由 glTF animation 与 skin 构建离线动画

参数: 

|名称|类型|描述|
|---|---|---|
|animData|GltfAnimationData|glTF 动画解析结果（通道、采样器）|
|skinData|GltfSkinData|关联的 skin（用于节点索引→关节索引映射）|
|accessors|Array<Any>|glTF accessor 数组|
|bufferViews|Array<Any>|glTF bufferView 数组|
|loadedBuffers|ArrayList<Array<UInt8>>|已加载的二进制缓冲列表|
|rawSkeleton|?RawSkeleton||

返回: 

- 填充好关键帧的 RawAnimation（已按时间排序）

### func buildRawSkeleton\(GltfSkinData,Array<Any>\)
```cj
public static func buildRawSkeleton(skinData: GltfSkinData, nodes: Array < Any >): RawSkeleton
```
由 glTF skin 与节点数据构建离线骨骼

参数: 

|名称|类型|描述|
|---|---|---|
|skinData|GltfSkinData|glTF skin 解析结果（关节节点索引、名称等）|
|nodes|Array<Any>|glTF 节点数组（元素为 HashMap<String, Any>）|

返回: 

- 填充好层级与局部休息姿势的 RawSkeleton

### func decodeAccessorFloats\(Int64,Int64,String,Int64,Int64,Array<UInt8>\)
```cj
public static func decodeAccessorFloats(componentType: Int64, count: Int64, typeStr: String, byteOffset: Int64, byteStride: Int64, buffer: Array < UInt8 >): Array < Float32 >
```
按标量字段与原始字节缓冲解码 accessor，返回 Float32 数组

参数: 

|名称|类型|描述|
|---|---|---|
|componentType|Int64|glTF 分量类型码（5120/5121/5122/5123/5125/5126）|
|count|Int64|元素个数|
|typeStr|String|分量布局（SCALAR/VEC2/VEC3/VEC4）|
|byteOffset|Int64|起始字节偏移（bufferView.byteOffset + accessor.byteOffset）|
|byteStride|Int64|元素间字节跨度；<=0 时按「分量数 × 分量字节数」推算|
|buffer|Array<UInt8>|原始字节缓冲|

返回: 

- 解码后的数值数组（长度 = count × 分量数）

### func readAccessorFloats\(Int,Array<Any>,Array<Any>,ArrayList<Array<UInt8>>\)
```cj
public static func readAccessorFloats(accessorIdx: Int, accessors: Array < Any >, bufferViews: Array < Any >, loadedBuffers: ArrayList < Array < UInt8 >>): Array < Float32 >
```
读取 accessor 全部数据并转为 Float32 数组

参数: 

|名称|类型|描述|
|---|---|---|
|accessorIdx|Int||
|accessors|Array<Any>||
|bufferViews|Array<Any>||
|loadedBuffers|ArrayList<Array<UInt8>>||

