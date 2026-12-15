# Class
## class GltfImportAdapter
```cj
public class GltfImportAdapter
```
glTF to offline skeleton/animation data adapter (all static methods)

### func buildRawAnimation\(GltfAnimationData,GltfSkinData,Array<Any>,Array<Any>,ArrayList<Array<UInt8>>,?RawSkeleton\)
```cj
public static func buildRawAnimation(animData: GltfAnimationData, skinData: GltfSkinData, accessors: Array < Any >, bufferViews: Array < Any >, loadedBuffers: ArrayList < Array < UInt8 >>, rawSkeleton!:?RawSkeleton = None): RawAnimation
```
Build offline animation from glTF animation and skin

Parameter: 

|Name|Type|Describe|
|---|---|---|
|animData|GltfAnimationData|Parsed glTF animation (channels, samplers)|
|skinData|GltfSkinData|Associated skin (for node-index to joint-index mapping)|
|accessors|Array<Any>|glTF accessor array|
|bufferViews|Array<Any>|glTF bufferView array|
|loadedBuffers|ArrayList<Array<UInt8>>|Loaded binary buffer list|
|rawSkeleton|?RawSkeleton||

Return: 

- RawAnimation with keyframes filled (sorted by time)

### func buildRawSkeleton\(GltfSkinData,Array<Any>\)
```cj
public static func buildRawSkeleton(skinData: GltfSkinData, nodes: Array < Any >): RawSkeleton
```
Build offline skeleton from glTF skin and node data

Parameter: 

|Name|Type|Describe|
|---|---|---|
|skinData|GltfSkinData|Parsed glTF skin (joint node indices, name, etc.)|
|nodes|Array<Any>|glTF node array (elements are HashMap<String, Any>)|

Return: 

- RawSkeleton with hierarchy and local rest poses filled

### func decodeAccessorFloats\(Int64,Int64,String,Int64,Int64,Array<UInt8>\)
```cj
public static func decodeAccessorFloats(componentType: Int64, count: Int64, typeStr: String, byteOffset: Int64, byteStride: Int64, buffer: Array < UInt8 >): Array < Float32 >
```
Decodes an accessor from scalar fields and a raw byte buffer into a Float32 array

Parameter: 

|Name|Type|Describe|
|---|---|---|
|componentType|Int64|glTF component type code (5120/5121/5122/5123/5125/5126)|
|count|Int64|Element count|
|typeStr|String|Component layout (SCALAR/VEC2/VEC3/VEC4)|
|byteOffset|Int64|Start byte offset (bufferView.byteOffset + accessor.byteOffset)|
|byteStride|Int64|Byte stride between elements; when <=0, numComponents × componentSize|
|buffer|Array<UInt8>|Raw byte buffer|

Return: 

- Decoded number array (length = count × component count)

### func readAccessorFloats\(Int,Array<Any>,Array<Any>,ArrayList<Array<UInt8>>\)
```cj
public static func readAccessorFloats(accessorIdx: Int, accessors: Array < Any >, bufferViews: Array < Any >, loadedBuffers: ArrayList < Array < UInt8 >>): Array < Float32 >
```
Reads all accessor data and converts it to a Float32 array

Parameter: 

|Name|Type|Describe|
|---|---|---|
|accessorIdx|Int||
|accessors|Array<Any>||
|bufferViews|Array<Any>||
|loadedBuffers|ArrayList<Array<UInt8>>||

