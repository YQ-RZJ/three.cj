# 接口
## interface IIndirectBuffer
```cj
public interface IIndirectBuffer
```
GPU 间接绘制缓冲接口：draw 参数（索引数/实例数等）由计算着色器写入

### prop drawCount: Int64
```cj
prop drawCount: Int64
```
缓冲承载的 draw 参数条目数（每条目按后端间接绘制步长布局）

### prop gpuHandle: GfxIndirectBufferHandle
```cj
prop gpuHandle: GfxIndirectBufferHandle
```
后端 GPU 句柄（绘制时以 submitIndirect 提交）

