# 类
## class JsonPolymorphicRegistry
```cj
public class JsonPolymorphicRegistry
```
多态反序列化注册表：kind（类名）→ 具体子类读取器

### func create\(String,JsonStreamReader\)
```cj
public static func create(typeName: String, reader: JsonStreamReader):?Any
```
按 kind 创建实例；未登记返回 None

参数: 

|名称|类型|描述|
|---|---|---|
|typeName|String||
|reader|JsonStreamReader||

### func isRegistered\(String\)
```cj
public static func isRegistered(typeName: String): Bool
```
判断 kind 是否已登记

参数: 

|名称|类型|描述|
|---|---|---|
|typeName|String||

### func register\(String,\(JsonStreamReader\)\->Any\)
```cj
public static func register(typeName: String, reader:(JsonStreamReader) -> Any): Bool
```
登记一个具体类型的读取器

参数: 

|名称|类型|描述|
|---|---|---|
|typeName|String|类型判别名（类名，对应 JSON 中的 "kind" 值）reader 读取器：接收 JsonStreamReader，返回该类型实例|
|reader|(JsonStreamReader)->Any||

返回: 

- 恒为 true（便于静态惰性字段初始化）

