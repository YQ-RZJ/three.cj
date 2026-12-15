# Class
## class JsonPolymorphicRegistry
```cj
class JsonPolymorphicRegistry
```
Polymorphic deserialization registry: kind (class name) -> concrete subclass reader

### func create\(String,JsonStreamReader\)
```cj
func create(typeName: String, reader: JsonStreamReader):?Any
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|typeName|String||
|reader|JsonStreamReader||

### func isRegistered\(String\)
```cj
func isRegistered(typeName: String): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|typeName|String||

### func register\(String,\(JsonStreamReader\)\->Any\)
```cj
func register(typeName: String, reader:(JsonStreamReader) -> Any): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|typeName|String||
|reader|(JsonStreamReader)->Any||

Return: 

- 

