# Class
## class ScenePass
```cj
public open class ScenePass <: Pass
```
Base post-processing pass for 3D scenes

### func init\(Scene,Camera\)
```cj
public init(scene: Scene, camera: Camera)
```
Constructs the scene base pass

Parameter: 

|Name|Type|Describe|
|---|---|---|
|scene|Scene|Scene to render|
|camera|Camera|Camera to render with|

### func release\(\)
```cj
public open override func release(): Bool
```
Releases the GPU resources held by the base pass

Return: 

- Always true

### func setSize\(Int64,Int64\)
```cj
public open override func setSize(width: Int64, height: Int64): Unit
```
Records the internal RT size

Parameter: 

|Name|Type|Describe|
|---|---|---|
|width|Int64|Width (pixels)|
|height|Int64|Height (pixels)|

### prop camera: Camera
```cj
public mut prop camera: Camera
```
Camera to render with

### prop renderHeight: Int64
```cj
public prop renderHeight: Int64
```
Internal RT height (pixels)

### prop renderWidth: Int64
```cj
public prop renderWidth: Int64
```
Internal RT width (pixels)

### prop scene: Scene
```cj
public mut prop scene: Scene
```
Scene to render

