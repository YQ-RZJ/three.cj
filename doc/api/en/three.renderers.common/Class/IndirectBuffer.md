# Class
## class IndirectBuffer
```cj
public open class IndirectBuffer <: IReleasable & IIndirectBuffer
```
GPU indirect draw buffer class

### func init\(Int64\)
```cj
public init(drawCount!: Int64 = 1)
```
Constructs an indirect draw buffer

Parameter: 

|Name|Type|Describe|
|---|---|---|
|drawCount|Int64|Number of draw argument entries, default 1 (clamped to 1 when less)|

### func release\(\)
```cj
public func release(): Bool
```
Releases the GPU handle and clears the local cache (idempotent)

Return: 

- true if this call actually released; false on repeat calls

### prop drawCount: Int64
```cj
public prop drawCount: Int64
```
Number of draw argument entries the buffer carries

### prop gpuHandle: GfxIndirectBufferHandle
```cj
public prop gpuHandle: GfxIndirectBufferHandle
```
Backend GPU handle (INVALID before creation or after release)

### prop releasable: Bool
```cj
public prop releasable: Bool
```
Whether resources are still held

