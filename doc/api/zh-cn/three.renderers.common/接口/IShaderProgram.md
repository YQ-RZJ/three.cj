# 接口
## interface IShaderProgram
```cj
public interface IShaderProgram
```
着色器程序接口：Material.onBeforeCompile 回调的 shaderobject 参数类型，
亦供后处理 pass 持有 / 编译 / 取提交句柄

### func compile\(\)
```cj
func compile(): Unit
```
编译着色器程序（无额外变体 #define）

### func compile\(Array<String>\)
```cj
func compile(extraDefines!: Array < String >): Unit
```
编译着色器程序（带变体 #define）

参数: 

|名称|类型|描述|
|---|---|---|
|extraDefines|Array<String>|额外的变体 #define 标志数组（如 "USE_MAP=1"）|

### func resetHandles\(\)
```cj
func resetHandles(): Unit
```
重置已编译句柄，使下一次 compile 强制重编译

### prop gfxProgramHandle: GfxProgramHandle
```cj
prop gfxProgramHandle: GfxProgramHandle
```
抽象层程序句柄（供 FullScreenQuad.submit 等提交路径取用）

