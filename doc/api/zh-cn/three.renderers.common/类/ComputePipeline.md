# 类
## class ComputePipeline
```cj
public open class ComputePipeline <: Pipeline
```
计算着色器管线

### func dispatchGroups\(Int64\)
```cj
public func dispatchGroups(count: Int64):(Int64, Int64, Int64)
```
按 workgroup 尺寸把元素数换算为 dispatch 组数（向上取整）

参数: 

|名称|类型|描述|
|---|---|---|
|count|Int64|待处理元素总数|

返回: 

- (组数 X, 组数 Y, 组数 Z)，各分量至少为 1

### func init\(\)
```cj
public init()
```
构造默认计算管线

### func setShader\(String,Array<String>\)
```cj
public func setShader(code: String, defines!: Array < String >= Array < String >()): Unit
```
设置计算着色器源码与编译宏

参数: 

|名称|类型|描述|
|---|---|---|
|code|String|计算着色器源码defines 编译宏数组，默认空|
|defines|Array<String>||

### var computeShader
```cj
public var computeShader: String
```
计算着色器代码

### var defines
```cj
public var defines: Array < String >
```
编译期宏定义（如 "USE_FOO=1"，随着色器一起参与编译缓存键）

### var workgroupX
```cj
public var workgroupX: Int64
```
workgroup X 尺寸（dispatch 组数换算用，默认 64）

### var workgroupY
```cj
public var workgroupY: Int64
```
workgroup Y 尺寸（默认 1）

### var workgroupZ
```cj
public var workgroupZ: Int64
```
workgroup Z 尺寸（默认 1）

