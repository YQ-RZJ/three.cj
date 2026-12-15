# Class
## class JsonStreamReader
```cj
class JsonStreamReader
```
0xfc

### func endArray\(\)
```cj
func endArray(): Unit
```


### func endObject\(\)
```cj
func endObject(): Unit
```


### func init\(InputStream\)
```cj
init(inputStream: InputStream)
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|inputStream|InputStream||

### func peek\(\)
```cj
func peek(): Option < JsonToken >
```
Return the next token without consuming it.
if returns None, means the end of the stream.

### func readName\(\)
```cj
func readName(): String
```


### func readValueBytes\(\)
```cj
func readValueBytes(): Array < Byte >
```
read the json raw data directly without specifying the type

### func readValue\(\)where T <: JsonStreamDeserializable < T >
```cj
func readValue < T >(): T where T <: JsonStreamDeserializable < T >
```


### func skip\(\)
```cj
func skip(): Unit
```


### func startArray\(\)
```cj
func startArray(): Unit
```


### func startObject\(\)
```cj
func startObject(): Unit
```


