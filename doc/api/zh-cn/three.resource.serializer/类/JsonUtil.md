# 类
## class JsonUtil
```cj
class JsonUtil
```


### func checkRefEq\(Any,?Any\)
```cj
func checkRefEq(thisAny: Any, thatAny:?Any): Bool
```


参数: 

|名称|类型|描述|
|---|---|---|
|thisAny|Any||
|thatAny|?Any||

### func streamFromJsonForAny\(JsonStreamReader\)
```cj
func streamFromJsonForAny(reader: JsonStreamReader): Any
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForArray\(JsonStreamReader\)where T <: JsonStreamDeserializable < T >
```cj
func streamFromJsonForArray < T >(reader: JsonStreamReader): Array < T > where T <: JsonStreamDeserializable < T >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForArryAny\(JsonStreamReader\)
```cj
func streamFromJsonForArryAny(reader: JsonStreamReader): Array < Any >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForHashMapAny\(JsonStreamReader\)
```cj
func streamFromJsonForHashMapAny(reader: JsonStreamReader): HashMap < String, Any >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForListAny\(JsonStreamReader\)
```cj
func streamFromJsonForListAny(reader: JsonStreamReader): ArrayList < Any >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForList\(JsonStreamReader\)where T <: JsonStreamDeserializable < T >
```cj
func streamFromJsonForList < T >(reader: JsonStreamReader): ArrayList < T > where T <: JsonStreamDeserializable < T >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForOptionAny\(JsonStreamReader\)
```cj
func streamFromJsonForOptionAny(reader: JsonStreamReader):?Any
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func toAnyStream\(ArrayList<Any>,JsonStreamWriter,?Any\)
```cj
func toAnyStream(obj: ArrayList < Any >, w: JsonStreamWriter, parent!:?Any = None): Unit
```


参数: 

|名称|类型|描述|
|---|---|---|
|obj|ArrayList<Any>||
|w|JsonStreamWriter||
|parent|?Any||

### func toModelStream\(Any,JsonStreamWriter,?Any\)
```cj
func toModelStream(obj: Any, w: JsonStreamWriter, parent!:?Any = None): Unit
```


参数: 

|名称|类型|描述|
|---|---|---|
|obj|Any||
|w|JsonStreamWriter||
|parent|?Any||

