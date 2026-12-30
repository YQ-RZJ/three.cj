# three.cj Web Runtime

`runtime.js` is the generic browser runtime for a `wasm32-wasi` three.cj
application. It owns the canvas, WebGL2 bridge, WebWindow, WebAudio, WebNet and
the WASI shim, so an application only exports four functions.

## Application contract

```text
three_app_boot(width, height) -> i32      1 = success
three_app_frame(deltaMs) -> i32           1 = continue, 0 = stop
three_app_resize(width, height) -> i32
three_app_shutdown() -> i32
three_host_malloc(size) -> pointer
three_host_free(pointer)
```

`three_base_*` names are accepted as legacy aliases.

Optional:

```text
three_host_call_ctors()
```

When present, the runtime uses it to run Cangjie constructors without entering
the command-style `_start` / `main` / `__wasm_call_dtors` path.

## Usage

```html
<canvas id="view"></canvas>
<script type="module">
  import { createThreeWebApp } from "./web-runtime/runtime.js";

  createThreeWebApp({
    canvas: document.getElementById("view"),
    wasmUrl: "./target/wasm32-unknown-wasi/release/bin/main.wasm",
    // audio: true,  // enable WebAudio in audio demos
  });
</script>
```

Options:

| option | meaning |
|---|---|
| `wasmUrl` | required, application `.wasm` URL |
| `canvas` | canvas element; a full-screen canvas is created if omitted |
| `container` | parent for an auto-created canvas |
| `width`, `height` | logical size; defaults to the canvas client size |
| `pixelRatio` | render pixel ratio; defaults to `devicePixelRatio` capped at 2 |
| `log` | optional element receiving WASI stdout |
| `status` | optional element receiving runtime status |
| `audio` | create and resume a WebAudio context; default `false` |
| `audioContext` | use an existing `AudioContext` |

Audio starts suspended in most browsers. Click or press a key on the page once;
the runtime resumes the context on the first gesture.

## Serving

The runtime loads `vendor/emscripten_gl_module.wasm` and the application wasm, so
serve the directory with a static HTTP server that sends correct MIME types:

```powershell
cd three
python web-runtime/serve.py 8000
```

`serve.py` sends COOP/COEP headers required by threaded (`--wasm-threads`)
builds. The runtime detects an imported `env.memory`, creates shared memory when
needed, pre-starts `thread-worker.js`, and implements `wasi.thread-spawn` by
calling the module's exported `wasi_thread_start` on that worker. Do not open
the HTML with `file://`.

## Network bridges

`vendor/webnet.js` provides two host bridges under `env`:

- HTTP: `three_web_http_request` / `three_web_free`, used by
  `three.network.http` under WASI;
- WebSocket: `three_web_ws_open/close/dispose/state/send/recv/error`, used by
  `std.net.TcpSocket` over the browser WebSocket bridge.

In threaded builds (`--wasm-threads`, shared memory) the runtime starts a
dedicated `vendor/webnet_worker.js` module worker. The main thread and every
wasm pthread worker own a slot in a shared `SharedArrayBuffer` control block
(`vendor/net_client.js`) and wake the network worker through a
`BroadcastChannel`; responses are awaited with `Atomics`. As a result
`TcpSocket.connect()` / `read()` / `write()` are strictly blocking in the
browser: wasm pthread workers wait with `Atomics.wait`, while the page main
thread (where browsers forbid `Atomics.wait`) spin-waits until the worker
responds. Non-threaded builds keep the in-thread fallback implementation.

### Tracy bridge

The wasm Tracy client (`libtracyc.a`, built by `three.cj-cxx`'s
`tracy_wasi_build.py`) has no raw TCP either. Its `three_tracy_*` socket imports
(`listen` / `accept` / `connect` / `send` / `recv` / `has_data` / `close`) are
served by the same `webnet_worker.js` over WebSocket to
[`scripts/tracy_wasm_bridge.py`](../scripts/tracy_wasm_bridge.py), which owns
the TCP endpoint that `scripts/tracy_receiver.py` connects to (default port
8086) and relays bytes as WebSocket binary frames. Start it before opening the
page:

```powershell
python scripts/tracy_wasm_bridge.py            # ws://127.0.0.1:8011/tracy + tcp 8086
python scripts/tracy_receiver.py --port 8086 --out captures/run1
```

`options.tracyBridgeUrl` (or `?tracy=0` to disable) controls the bridge URL used
by the runtime.

## Updating the vendored bridge

`vendor/` contains a published copy of the cxx WebGL/WebWindow/WebAudio/WebNet
host bridges. After rebuilding `three.cj-cxx-hub`, synchronize them with:

```powershell
cd three.cj-cxx-hub
python .github/scripts/sync_web_runtime.py
```
