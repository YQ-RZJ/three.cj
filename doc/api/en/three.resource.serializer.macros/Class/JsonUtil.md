# Class
## class JsonUtil
```cj
class JsonUtil
```


### func checkRefEq\(Any,?Any\)
```cj
func checkRefEq(thisAny: Any, thatAny:?Any): Bool
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|thisAny|Any||
|thatAny|?Any||

### func streamFromJsonForAny\(JsonStreamReader\)
```cj
func streamFromJsonForAny(reader: JsonStreamReader): Any
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForArray\(JsonStreamReader\)where T <: JsonStreamDeserializable < T >
```cj
func streamFromJsonForArray < T >(reader: JsonStreamReader): Array < T > where T <: JsonStreamDeserializable < T >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForArryAny\(JsonStreamReader\)
```cj
func streamFromJsonForArryAny(reader: JsonStreamReader): Array < Any >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForHashMapAny\(JsonStreamReader\)
```cj
func streamFromJsonForHashMapAny(reader: JsonStreamReader): HashMap < String, Any >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForListAny\(JsonStreamReader\)
```cj
func streamFromJsonForListAny(reader: JsonStreamReader): ArrayList < Any >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForList\(JsonStreamReader\)where T <: JsonStreamDeserializable < T >
```cj
func streamFromJsonForList < T >(reader: JsonStreamReader): ArrayList < T > where T <: JsonStreamDeserializable < T >
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForOptionAny\(JsonStreamReader\)
```cj
func streamFromJsonForOptionAny(reader: JsonStreamReader):?Any
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|reader|JsonStreamReader||

### func toAnyStream\(ArrayList<Any>,JsonStreamWriter,?Any\)
```cj
func toAnyStream(obj: ArrayList < Any >, w: JsonStreamWriter, parent!:?Any = None): Unit
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|obj|ArrayList<Any>||
|w|JsonStreamWriter||
|parent|?Any||

### func toModelStream\(Any,JsonStreamWriter,?Any\)
```cj
func toModelStream(obj: Any, w: JsonStreamWriter, parent!:?Any = None): Unit
```


Parameter: 

|Name|Type|Describe|
|---|---|---|
|obj|Any||
|w|JsonStreamWriter||
|parent|?Any||

