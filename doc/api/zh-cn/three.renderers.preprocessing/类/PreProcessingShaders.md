# 类
## class PreProcessingShaders
```cj
public class PreProcessingShaders
```
预处理 pass 内部着色器注册表

### func get\(String\)
```cj
public static func get(name: String):?IShaderProgram
```
取预渲染 shader 程序（未注册返回 None）

参数: 

|名称|类型|描述|
|---|---|---|
|name|String|注册名|

返回: 

- 着色器程序或 None

### func initialize\(\)
```cj
public static func initialize(): Unit
```
注册全部预渲染 shader（幂等）

