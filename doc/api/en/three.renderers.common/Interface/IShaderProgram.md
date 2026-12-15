# Interface
## interface IShaderProgram
```cj
public interface IShaderProgram
```
Shader program interface: shaderobject parameter type for Material.onBeforeCompile callback,
also held / compiled / handle-accessed by post-processing passes

### func compile\(\)
```cj
func compile(): Unit
```
Compiles the shader program (no extra variant #define)

### func compile\(Array<String>\)
```cj
func compile(extraDefines!: Array < String >): Unit
```
Compiles the shader program (with variant #defines)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|extraDefines|Array<String>|Extra variant #define flag array (e.g. "USE_MAP=1")|

### func resetHandles\(\)
```cj
func resetHandles(): Unit
```
Resets compiled handles so the next compile forces a recompile

### prop gfxProgramHandle: GfxProgramHandle
```cj
prop gfxProgramHandle: GfxProgramHandle
```
Abstraction-layer program handle (used by FullScreenQuad.submit etc.)

