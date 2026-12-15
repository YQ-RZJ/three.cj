# Class
## class PreProcessingShaders
```cj
public class PreProcessingShaders
```
Pre-processing pass internal shader registry

### func get\(String\)
```cj
public static func get(name: String):?IShaderProgram
```
Gets a pre-render shader program (None when unregistered)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|name|String|Registration name|

Return: 

- Shader program or None

### func initialize\(\)
```cj
public static func initialize(): Unit
```
Registers all pre-render shaders (idempotent)

