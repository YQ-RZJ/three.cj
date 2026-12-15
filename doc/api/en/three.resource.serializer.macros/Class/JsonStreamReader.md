# Class
## class JsonStreamReader
```cj
public class JsonStreamReader
```
0xfc

### func endArray\(\)
```cj
@OverflowWrapping
public func endArray(): Unit
```


### func endObject\(\)
```cj
@OverflowWrapping
public func endObject(): Unit
```


### func init\(InputStream\)
```cj
public init(inputStream: InputStream)
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|inputStream|InputStream||

### func peek\(\)
```cj
public func peek(): Option < JsonToken >
```
Return the next token without consuming it.
if returns None, means the end of the stream.

### func readName\(\)
```cj
@OverflowWrapping
public func readName(): String
```


### func readValueBytes\(\)
```cj
public func readValueBytes(): Array < Byte >
```
read the json raw data directly without specifying the type

### func readValue\(\)where T <: JsonStreamDeserializable < T >
```cj
@Frozen
public func readValue < T >(): T where T <: JsonStreamDeserializable < T >
```


### func skip\(\)
```cj
public func skip(): Unit
```


### func startArray\(\)
```cj
@OverflowWrapping
public func startArray(): Unit
```


### func startObject\(\)
```cj
@OverflowWrapping
public func startObject(): Unit
```


