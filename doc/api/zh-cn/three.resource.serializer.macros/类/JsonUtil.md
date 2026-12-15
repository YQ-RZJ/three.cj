# 类
## class JsonUtil
```cj
public class JsonUtil
```


### func checkRefEq\(Any,?Any\)
```cj
public static func checkRefEq(thisAny: Any, thatAny:?Any): Bool
```


参数: 

|名称|类型|描述|
|---|---|---|
|thisAny|Any||
|thatAny|?Any||

### func streamFromJsonForAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForAny(reader: JsonStreamReader): Any
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForArray\(JsonStreamReader\)where T <: JsonStreamDeserializable < T >
```cj
public static func streamFromJsonForArray < T >(reader: JsonStreamReader): Array < T > where T <: JsonStreamDeserializable < T >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForArryAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForArryAny(reader: JsonStreamReader): Array < Any >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForHashMapAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForHashMapAny(reader: JsonStreamReader): HashMap < String, Any >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForListAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForListAny(reader: JsonStreamReader): ArrayList < Any >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForList\(JsonStreamReader\)where T <: JsonStreamDeserializable < T >
```cj
public static func streamFromJsonForList < T >(reader: JsonStreamReader): ArrayList < T > where T <: JsonStreamDeserializable < T >
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func streamFromJsonForOptionAny\(JsonStreamReader\)
```cj
public static func streamFromJsonForOptionAny(reader: JsonStreamReader):?Any
```


参数: 

|名称|类型|描述|
|---|---|---|
|reader|JsonStreamReader||

### func toAnyStream\(ArrayList<Any>,JsonStreamWriter,?Any\)
```cj
public static func toAnyStream(obj: ArrayList < Any >, w: JsonStreamWriter, parent!:?Any = None): Unit
```


参数: 

|名称|类型|描述|
|---|---|---|
|obj|ArrayList<Any>||
|w|JsonStreamWriter||
|parent|?Any||

### func toModelStream\(Any,JsonStreamWriter,?Any\)
```cj
public static func toModelStream(obj: Any, w: JsonStreamWriter, parent!:?Any = None): Unit
```


参数: 

|名称|类型|描述|
|---|---|---|
|obj|Any||
|w|JsonStreamWriter||
|parent|?Any||

