# Enum
## enum JsonToken
```cj
public enum JsonToken <: Equatable < JsonToken > & Hashable
```


### JsonStreamBeginArray
```cj
JsonStreamBeginArray
```


### JsonStreamBeginObject
```cj
JsonStreamBeginObject
```


### JsonStreamBool
```cj
JsonStreamBool
```


### JsonStreamEndArray
```cj
JsonStreamEndArray
```


### JsonStreamEndObject
```cj
JsonStreamEndObject
```


### JsonStreamName
```cj
JsonStreamName
```


### JsonStreamNull
```cj
JsonStreamNull
```


### JsonStreamNumber
```cj
JsonStreamNumber
```


### JsonStreamString
```cj
JsonStreamString
```


### func \!=\(JsonToken\)
```cj
public operator func !=(that: JsonToken): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|that|JsonToken||

### func ==\(JsonToken\)
```cj
public operator func ==(that: JsonToken): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|that|JsonToken||

### func hashCode\(\)
```cj
public func hashCode(): Int64
```


