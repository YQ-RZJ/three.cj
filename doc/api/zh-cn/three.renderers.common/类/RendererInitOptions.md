# 类
## class RendererInitOptions
```cj
public class RendererInitOptions
```
渲染器启动配置

### func init\(Bool,UInt32,UInt32,UInt8,UInt8,Bool,Bool\)
```cj
public init(vsync!: Bool = false, msaa!: UInt32 = GfxResetFlag.NONE, maxAnisotropy!: UInt32 = GfxResetFlag.NONE, numBackBuffers!: UInt8 = 2u8, maxFrameLatency!: UInt8 = 2u8, debug!: Bool = false, profile!: Bool = false)
```
构造渲染器启动配置

参数: 

|名称|类型|描述|
|---|---|---|
|vsync|Bool|是否开启垂直同步（默认 false，即不锁定刷新率）msaa 多重采样档位（默认 0，关闭）maxAnisotropy 最大各向异性过滤（默认 0，不启用）numBackBuffers 后备缓冲数量（默认 2）maxFrameLatency 允许的最大帧排队数（默认 2）debug 是否启用后端调试模式（默认 false）profile 是否启用后端性能剖析（默认 false）|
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
计算对应的后端重置/呈现标志位

返回: 

- GfxResetFlag 组合后的标志位

### var debug
```cj
public var debug: Bool
```
是否启用后端调试模式（bgfx Init.debug）

### var maxAnisotropy
```cj
public var maxAnisotropy: UInt32
```
最大各向异性过滤（0 = 不启用）

### var maxFrameLatency
```cj
public var maxFrameLatency: UInt8
```
允许的最大帧排队数

### var msaa
```cj
public var msaa: UInt32
```
多重采样档位，取 GfxResetFlag.MSAA_* 常量（0 表示关闭）

### var numBackBuffers
```cj
public var numBackBuffers: UInt8
```
后备缓冲数量（1~MAX_BACK_BUFFERS）

### var profile
```cj
public var profile: Bool
```
是否启用后端性能剖析（bgfx Init.profile）

### var vsync
```cj
public var vsync: Bool
```
是否开启垂直同步

