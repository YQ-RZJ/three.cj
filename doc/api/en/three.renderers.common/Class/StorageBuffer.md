# Class
## class StorageBuffer
```cj
public open class StorageBuffer <: IReleasable
```
Storage buffer class

### func init\(Array<UInt8>,Bool\)
```cj
public init(data!: Array < UInt8 >=[], readOnly!: Bool = false)
```
Constructs a storage buffer

Parameter: 

|Name|Type|Describe|
|---|---|---|
|data|Array<UInt8>|Initial byte datareadOnly Whether read-only, default false (readable/writable by compute shaders)|
|readOnly|Bool||

### func markNeedsUpdate\(\)
```cj
public func markNeedsUpdate(): Unit
```
Marks the data for upload (call after modifying the data in place)

### func release\(\)
```cj
public func release(): Bool
```
Releases the GPU handle and clears the local cache (idempotent)

Return: 

- true if this call actually released; false on repeat calls

### func setData\(Array<UInt8>\)
```cj
public func setData(bytes: Array < UInt8 >): Unit
```
Updates the CPU-side data and marks it for upload

Parameter: 

|Name|Type|Describe|
|---|---|---|
|bytes|Array<UInt8>|New byte data|

### prop releasable: Bool
```cj
public prop releasable: Bool
```
Whether resources are still held

### var byteSize
```cj
public var byteSize: Int64
```
Byte size

### var data
```cj
public var data: Array < UInt8 >
```
CPU-side byte data

### var needsUpdate
```cj
public var needsUpdate: Bool
```
Data needs-update flag (when set, the GPU buffer is recreated on the next compute binding)

### var readOnly
```cj
public var readOnly: Bool
```
Whether read-only (read-only buffers are created with COMPUTE_READ and bound with Read access)

