# Base WASI 浏览器测试

## 构建

```powershell
cd C:\workspace\Web\24w\three.cj\three
cjpm build --target wasm32-unknown-wasi --release

cd test\windows\base
cjpm build --target wasm32-unknown-wasi
```

## 运行

```powershell
cd C:\workspace\Web\24w\three.cj\three
python web-runtime\serve.py 8010
```

打开：

```text
http://127.0.0.1:8010/three/test/windows/base/
```

页面直接使用通用 `web-runtime/runtime.js`，不再维护 `web/host.js` 或测试专用的 `serve.py`。
