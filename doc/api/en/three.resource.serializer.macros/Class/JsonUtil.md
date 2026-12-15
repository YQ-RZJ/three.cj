# Class
## class JsonUtil
```cj
public class JsonUtil
```


### func checkRefEq\(Any,?Any\)
```cj
public static func checkRefEq(thisAny: Any, thatAny:?Any): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|thisAny|Any||
|thatAny|?Any||

### func streamFromJsonForAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForAny(reader: JsonStreamReader): Any
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForArray\(JsonStreamReader\)where T <: JsonStreamDeserializable < T >
```cj
public static func streamFromJsonForArray < T >(reader: JsonStreamReader): Array < T > where T <: JsonStreamDeserializable < T >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForArryAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForArryAny(reader: JsonStreamReader): Array < Any >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForHashMapAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForHashMapAny(reader: JsonStreamReader): HashMap < String, Any >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForListAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForListAny(reader: JsonStreamReader): ArrayList < Any >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForList\(JsonStreamReader\)where T <: JsonStreamDeserializable < T >
```cj
public static func streamFromJsonForList < T >(reader: JsonStreamReader): ArrayList < T > where T <: JsonStreamDeserializable < T >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForOptionAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForOptionAny(reader: JsonStreamReader):?Any
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func toAnyStream\(ArrayList<Any>,JsonStreamWriter,?Any\)
```cj
public static func toAnyStream(obj: ArrayList < Any >, w: JsonStreamWriter, parent!:?Any = None): Unit
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|obj|ArrayList<Any>||
|w|JsonStreamWriter||
|parent|?Any||

### func toModelStream\(Any,JsonStreamWriter,?Any\)
```cj
public static func toModelStream(obj: Any, w: JsonStreamWriter, parent!:?Any = None): Unit
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|obj|Any||
|w|JsonStreamWriter||
|parent|?Any||

