# Class
## class RendererInitOptions
```cj
public class RendererInitOptions
```
Renderer startup configuration

### func init\(Bool,UInt32,UInt32,UInt8,UInt8,Bool,Bool\)
```cj
public init(vsync!: Bool = false, msaa!: UInt32 = GfxResetFlag.NONE, maxAnisotropy!: UInt32 = GfxResetFlag.NONE, numBackBuffers!: UInt8 = 2u8, maxFrameLatency!: UInt8 = 2u8, debug!: Bool = false, profile!: Bool = false)
```
Constructs the renderer startup configuration

Parameter: 

|Name|Type|Describe|
|---|---|---|
|vsync|Bool|Enable vertical sync (default false, refresh rate not capped)msaa Multisample level (default 0, off)maxAnisotropy Maximum anisotropy filtering (default 0, disabled)numBackBuffers Number of back buffers (default 2)maxFrameLatency Maximum queued frames allowed (default 2)debug Enable backend debug mode (default false)profile Enable backend profiling (default false)|
|msaa|UInt32||
|maxAnisotropy|UInt32||
|numBackBuffers|UInt8||
|maxFrameLatency|UInt8||
|debug|Bool||
|profile|Bool||

### func toResetFlags\(\)
```cj
public func toResetFlags(): UInt32
```
Computes the corresponding backend reset/presentation flags

Return: 

- Combined GfxResetFlag bits

### var debug
```cj
public var debug: Bool
```
Enable backend debug mode (bgfx Init.debug)

### var maxAnisotropy
```cj
public var maxAnisotropy: UInt32
```
Maximum anisotropy filtering (0 = disabled)

### var maxFrameLatency
```cj
public var maxFrameLatency: UInt8
```
Maximum queued frames allowed

### var msaa
```cj
public var msaa: UInt32
```
Multisample level, using GfxResetFlag.MSAA_* constants (0 = off)

### var numBackBuffers
```cj
public var numBackBuffers: UInt8
```
Number of back buffers (1..MAX_BACK_BUFFERS)

### var profile
```cj
public var profile: Bool
```
Enable backend profiling (bgfx Init.profile)

### var vsync
```cj
public var vsync: Bool
```
Enable vertical sync

