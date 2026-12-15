# Class
## class JsonPolymorphicRegistry
```cj
public class JsonPolymorphicRegistry
```
Polymorphic deserialization registry: kind (class name) -> concrete subclass reader

### func create\(String,JsonStreamReader\)
```cj
public static func create(typeName: String, reader: JsonStreamReader):?Any
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|typeName|String||
|reader|JsonStreamReader||

### func isRegistered\(String\)
```cj
public static func isRegistered(typeName: String): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|typeName|String||

### func register\(String,\(JsonStreamReader\)\->Any\)
```cj
public static func register(typeName: String, reader:(JsonStreamReader) -> Any): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|typeName|String||
|reader|(JsonStreamReader)->Any||

Return: 

- 

