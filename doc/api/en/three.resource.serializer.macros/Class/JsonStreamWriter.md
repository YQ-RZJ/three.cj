# Class
## class JsonStreamWriter
```cj
public class JsonStreamWriter
```


### func endArray\(\)
```cj
@OverflowWrapping
public func endArray(): Unit
```
end array need to check if the state is after an array

### func endObject\(\)
```cj
@OverflowWrapping
public func endObject(): Unit
```


### func flush\(\)
```cj
public func flush(): Unit
```


### func init\(OutputStream\)
```cj
public init(out: OutputStream)
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|out|OutputStream||

### func jsonValue\(String\)
```cj
@OverflowWrapping
public func jsonValue(value: String): JsonStreamWriter
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|value|String||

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


### func writeName\(String\)
```cj
@OverflowWrapping
public func writeName(name: String): JsonStreamWriter
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|name|String||

### func writeNullValue\(\)
```cj
@OverflowWrapping
public func writeNullValue(): JsonStreamWriter
```


### func writeValue\(T\)where T <: JsonStreamSerializable
```cj
public func writeValue < T >(v: T): JsonStreamWriter where T <: JsonStreamSerializable
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|v|T||

### var writeConfig
```cj
public var writeConfig: WriteConfig = WriteConfig.compact
```


