# GUI WASI 浏览器测试

## 构建

```powershell
cd C:\workspace\Web\24w\three.cj\three
cjpm build --target wasm32-unknown-wasi --release

cd test\windows\gui
cjpm build --target wasm32-unknown-wasi
```

## 运行

```powershell
cd C:\workspace\Web\24w\three.cj\three
python web-runtime\serve.py 8010
```

打开：

```text
http://127.0.0.1:8010/three/test/windows/gui/
```

测试依次覆盖：

- 无 UI 的声明式 `Window`
- 声明式 UI + ImGui
- 自定义控件与 DrawList

WASI 下 `res/simhei.ttf` 通过 HTTP 桥读取，再以内存字体加入 ImGui 图集，避免浏览器没有进程工作目录文件访问的问题。

预期日志包含 `[PASS] 无 Gui 窗口`、`Gui 启用：UiContext 已初始化`、`[font] HTTP 图集构建完成: true` 和 `all 3 tests finished`。
