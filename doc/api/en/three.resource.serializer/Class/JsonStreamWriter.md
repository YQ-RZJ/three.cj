# Class
## class JsonStreamWriter
```cj
class JsonStreamWriter
```


### func endArray\(\)
```cj
func endArray(): Unit
```
end array need to check if the state is after an array

### func endObject\(\)
```cj
func endObject(): Unit
```


### func flush\(\)
```cj
func flush(): Unit
```


### func init\(OutputStream\)
```cj
init(out: OutputStream)
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|out|OutputStream||

### func jsonValue\(String\)
```cj
func jsonValue(value: String): JsonStreamWriter
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|value|String||

### func startArray\(\)
```cj
func startArray(): Unit
```


### func startObject\(\)
```cj
func startObject(): Unit
```


### func writeName\(String\)
```cj
func writeName(name: String): JsonStreamWriter
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|name|String||

### func writeNullValue\(\)
```cj
func writeNullValue(): JsonStreamWriter
```


### func writeValue\(T\)where T <: JsonStreamSerializable
```cj
func writeValue < T >(v: T): JsonStreamWriter where T <: JsonStreamSerializable
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|v|T||

### var writeConfig
```cj
var writeConfig: WriteConfig = WriteConfig.compact
```


