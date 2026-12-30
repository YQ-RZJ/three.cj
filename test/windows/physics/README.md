# Physics WASI 浏览器测试

## 构建

```powershell
cd C:\workspace\Web\24w\three.cj\three
cjpm build --target wasm32-unknown-wasi --release

cd test\windows\physics
cjpm build --target wasm32-unknown-wasi
```

## 运行

```powershell
cd C:\workspace\Web\24w\three.cj\three
python web-runtime\serve.py 8010
```

打开：

```text
http://127.0.0.1:8010/three/test/windows/physics/
```

测试运行 1200 帧后自动关闭，覆盖：

- 碰撞查询：`PASS: 11 / FAIL: 0`
- 刚体、球体、胶囊、圆柱、约束、Mesh/ConvexHull/Compound
- 碰撞事件监听器
- 高级验证：电机、软体、载具、高度场、调试绘制、滑块、约束类型、布娃娃、角色控制器

浏览器没有文件系统，`physics_*.log` 不再落盘；高级验证结果会直接输出到页面日志和 DevTools Console，预期末尾为 `advanced verification done: 42 pass, 0 fail`。
