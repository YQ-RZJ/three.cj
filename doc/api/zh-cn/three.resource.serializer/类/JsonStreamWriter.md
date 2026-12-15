# 类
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


参数: 

|名称|类型|描述|
|---|---|---|
|out|OutputStream||

### func jsonValue\(String\)
```cj
func jsonValue(value: String): JsonStreamWriter
```


参数: 

|名称|类型|描述|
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


参数: 

|名称|类型|描述|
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


参数: 

|名称|类型|描述|
|---|---|---|
|v|T||

### var writeConfig
```cj
var writeConfig: WriteConfig = WriteConfig.compact
```


