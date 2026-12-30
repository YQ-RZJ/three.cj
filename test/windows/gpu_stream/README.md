# gpu_stream WebGL2 demo

This demo runs the `three.test.windows.gpu_stream` scene as `wasm32-wasi` in a
browser.

## Capability note

WebGL2 has no compute shaders and no shader storage buffers (SSBO), so this
demo reports `compute supported: false`. That is a platform capability limit,
not a regression: the instanced vertex-stream path still renders through
WebGL2, while the compute/SSBO path stays native-only.

## Build

```powershell
cd C:\workspace\Web\24w\three.cj\three
cjpm build --target wasm32-unknown-wasi --release

cd C:\workspace\Web\24w\three.cj\three\test\windows\gpu_stream
cjpm build --target wasm32-unknown-wasi
```

Artifact:

```text
test/windows/gpu_stream/target/wasm32-unknown-wasi/release/bin/main.wasm
```

## Serve

```powershell
cd C:\workspace\Web\24w\three.cj\three
python web-runtime/serve.py 8010
```

Open:

```text
http://127.0.0.1:8010/three/test/windows/gpu_stream/
```
