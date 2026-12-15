# Class
## class PassUtils
```cj
public class PassUtils
```
Pass marshalling utilities (static methods only, no instance state)

### func writeFloatsToBytes\(PtrArray<UInt8>,Array<Float64>,Int64\)
```cj
public static func writeFloatsToBytes(dst: PtrArray < UInt8 >, values: Array < Float64 >, count: Int64): Unit
```
Writes a Float64 numeric array as Float32 into a UInt8 upload buffer (vertex buffer)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|dst|PtrArray<UInt8>|Target byte buffer|
|values|Array<Float64>|Source numeric array|
|count|Int64|Number of elements to write|

### func writeFloats\(PtrArray<Float32>,Array<Float64>,Int64\)
```cj
public static func writeFloats(dst: PtrArray < Float32 >, values: Array < Float64 >, count: Int64): Unit
```
Writes a Float64 numeric array as Float32 into a PtrArray upload buffer

Parameter: 

|Name|Type|Describe|
|---|---|---|
|dst|PtrArray<Float32>|Target buffer|
|values|Array<Float64>|Source numeric array|
|count|Int64|Number of elements to write|

### func writeUInt16Bytes\(PtrArray<UInt8>,Array<UInt16>,Int64\)
```cj
public static func writeUInt16Bytes(dst: PtrArray < UInt8 >, values: Array < UInt16 >, count: Int64): Unit
```
Writes a UInt16 array as little-endian bytes into a UInt8 upload buffer (index buffer)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|dst|PtrArray<UInt8>|Target byte buffer|
|values|Array<UInt16>|Index array|
|count|Int64|Number of elements to write|

### func writeUInt8Bytes\(PtrArray<UInt8>,Array<UInt8>,Int64\)
```cj
public static func writeUInt8Bytes(dst: PtrArray < UInt8 >, values: Array < UInt8 >, count: Int64): Unit
```
Writes a UInt8 array into a UInt8 upload buffer (texture initial data)

Parameter: 

|Name|Type|Describe|
|---|---|---|
|dst|PtrArray<UInt8>|Target byte buffer|
|values|Array<UInt8>|Source byte array|
|count|Int64|Number of elements to write|

