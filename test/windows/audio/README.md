# audio WebGL/WebAudio demo

This demo runs the `three.test.windows.audio` scene as `wasm32-wasi` in a
browser:

- WebGL2 renders the ground and the moving sound-source sphere.
- WebAudio plays `res/sound.mp3` through the OpenAL-compatible host bridge.
- Audio bytes are fetched by `three.network.http` (synchronous XHR bridge) and
  decoded in wasm with miniaudio, so the same `AudioBuffer`/`PositionalAudio`
  path is used as on desktop.

## Build

```powershell
cd C:\workspace\Web\24w\three.cj\three
cjpm build --target wasm32-unknown-wasi --release

cd C:\workspace\Web\24w\three.cj\three\test\windows\audio
cjpm build --target wasm32-unknown-wasi
```

Artifact:

```text
test/windows/audio/target/wasm32-unknown-wasi/release/bin/main.wasm
```

## Serve

```powershell
cd C:\workspace\Web\24w\three.cj\three
python web-runtime/serve.py 8000
```

Open:

```text
http://localhost:8000/three/test/windows/audio/
```

Click the canvas once if the browser keeps the AudioContext suspended.

## Notes

- The demo uses `WindowEngine.start()` and `stepFrame()` in the WASI host
  model: the browser owns the frame clock.
- The generic runtime is `three/web-runtime/runtime.js`.
- Capture, HRTF and the eight advanced effect factories depend on host support;
  the current WebAudio bridge is intentionally partial and reports those
  capabilities as unavailable without blocking rendering/playback.
