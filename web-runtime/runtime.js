/**
 * Generic browser runtime for three.cj wasm32-wasi applications.
 *
 * It owns the canvas, WebGL2 bridge, WebWindow, WebAudio, WebNet and the WASI
 * shim. An application only needs to export:
 *
 *   three_app_boot(width, height) -> i32
 *   three_app_frame(deltaMs) -> i32
 *   three_app_resize(width, height) -> i32
 *   three_app_shutdown() -> i32
 *
 * Legacy three_base_* names are accepted as aliases.
 */

import { createWebglRuntime } from "./vendor/webgl.js";
import { createWebwindowImports } from "./vendor/webwindow.js";
import { createWebaudioImports } from "./vendor/webaudio.js";
import { createWebnetImports } from "./vendor/webnet.js";
import { createNetSharedControl } from "./vendor/net_client.js";

class WasiExit extends Error {
  constructor(code) {
    super(`WASI exit ${code}`);
    this.code = code;
  }
}

class Parked extends Error {
  constructor() {
    super("three_host_call_ctors fallback park");
  }
}

function defaultPixelRatio() {
  return Math.min(typeof window !== "undefined" ? window.devicePixelRatio || 1 : 1, 2);
}

function canvasPixelSize(canvas, options) {
  const ratio = Number(options.pixelRatio) > 0 ? Number(options.pixelRatio) : defaultPixelRatio();
  const width = Number(options.width) > 0
    ? Number(options.width)
    : Math.max(1, canvas.clientWidth || 1280);
  const height = Number(options.height) > 0
    ? Number(options.height)
    : Math.max(1, canvas.clientHeight || 720);
  return {
    width: Math.max(1, Math.floor(width * ratio)),
    height: Math.max(1, Math.floor(height * ratio)),
  };
}

/**
 * Read the imported env.memory limits from a wasm binary. Threaded builds
 * (--wasm-threads) import a shared memory instead of exporting one.
 */
function readMemoryImportLimits(bytes) {
  let p = 8;
  const decoder = new TextDecoder("utf-8");
  const u32 = () => {
    let result = 0;
    let shift = 0;
    let b;
    do {
      b = bytes[p++];
      result |= (b & 0x7f) << shift;
      shift += 7;
    } while (b & 0x80);
    return result >>> 0;
  };
  const skipName = () => {
    const len = u32();
    const s = decoder.decode(bytes.subarray(p, p + len));
    p += len;
    return s;
  };
  while (p < bytes.length) {
    const id = bytes[p++];
    const size = u32();
    const end = p + size;
    if (id === 2) {
      const count = u32();
      for (let i = 0; i < count; i++) {
        const mod = skipName();
        const field = skipName();
        const kind = bytes[p++];
        if (kind === 2) {
          const flags = u32();
          const min = u32();
          const max = (flags & 1) ? u32() : null;
          if (mod === "env" && field === "memory") {
            return { min, max, shared: (flags & 2) !== 0 };
          }
        } else if (kind === 0) {
          u32();
        } else if (kind === 1) {
          p++;
          u32();
        } else if (kind === 3) {
          p += 2;
        } else if (kind === 4) {
          skipName();
          skipName();
        }
      }
    }
    p = end;
  }
  return null;
}

function createWasiImports(state) {
  const view = () => new DataView(state.memoryProxy.buffer);
  const decoder = new TextDecoder("utf-8");

  function writeStdout(fd, iovsPtr, iovsLen, nwrittenPtr) {
    const dv = view();
    let total = 0;
    let text = "";
    for (let i = 0; i < iovsLen; i++) {
      const base = iovsPtr + i * 8;
      const ptr = dv.getUint32(base, true);
      const len = dv.getUint32(base + 4, true);
      const copy = new Uint8Array(len);
      copy.set(new Uint8Array(state.memoryProxy.buffer, ptr, len));
      text += decoder.decode(copy);
      total += len;
    }
    dv.setUint32(nwrittenPtr, total, true);
    if (text.length) {
      if (fd === 2) console.error(text);
      else console.log(text);
      if (state.logElement) state.logElement.textContent += text;
    }
    return 0;
  }

  return {
    args_sizes_get(argcPtr, argvBufSizePtr) {
      view().setUint32(argcPtr, 0, true);
      view().setUint32(argvBufSizePtr, 0, true);
      return 0;
    },
    args_get() { return 0; },
    environ_sizes_get(countPtr, sizePtr) {
      view().setUint32(countPtr, 0, true);
      view().setUint32(sizePtr, 0, true);
      return 0;
    },
    environ_get() { return 0; },
    clock_res_get(_clockId, outPtr) {
      view().setBigUint64(outPtr, 1000000n, true);
      return 0;
    },
    clock_time_get(clockId, _precision, outPtr) {
      const ns = clockId === 0
        ? BigInt(Date.now()) * 1000000n
        : BigInt(Math.floor(performance.now() * 1000000));
      view().setBigUint64(outPtr, ns, true);
      return 0;
    },
    fd_close() { return 0; },
    fd_fdstat_get(_fd, statPtr) {
      const bytes = new Uint8Array(state.memoryProxy.buffer, statPtr, 24);
      bytes.fill(0);
      bytes[0] = 2;
      return 0;
    },
    fd_fdstat_set_flags() { return 0; },
    fd_filestat_get(_fd, statPtr) {
      new Uint8Array(state.memoryProxy.buffer, statPtr, 64).fill(0);
      return 0;
    },
    fd_read(_fd, _iovsPtr, _iovsLen, nreadPtr) {
      view().setUint32(nreadPtr, 0, true);
      return 0;
    },
    fd_seek(_fd, _offset, _whence, newOffsetPtr) {
      view().setBigUint64(newOffsetPtr, 0n, true);
      return 0;
    },
    fd_write(fd, iovsPtr, iovsLen, nwrittenPtr) {
      return writeStdout(fd, iovsPtr, iovsLen, nwrittenPtr);
    },
    fd_prestat_get() { return 8; },
    fd_prestat_dir_name() { return 8; },
    path_filestat_get() { return 44; },
    path_open() { return 8; },
    poll_oneoff(_inPtr, _outPtr, _nsubscriptions, neventsPtr) {
      view().setUint32(neventsPtr, 0, true);
      return 0;
    },
    random_get(bufPtr, bufLen) {
      const bytes = new Uint8Array(state.memoryProxy.buffer, bufPtr, bufLen);
      if (typeof crypto !== "undefined" && crypto.getRandomValues) {
        const random = new Uint8Array(bufLen);
        crypto.getRandomValues(random);
        bytes.set(random);
      }
      return 0;
    },
    sched_yield() { return 0; },
    proc_exit(code) { throw new WasiExit(code); },
  };
}

function createTracyFallback(env) {
  return new Proxy(env, {
    get(target, prop, receiver) {
      if (prop in target) {
        const value = Reflect.get(target, prop, receiver);
        if (typeof value !== "function") return value;
        return (...args) => {
          try {
            return value(...args);
          } catch (error) {
            console.error(`three-web-runtime: env.${String(prop)} failed`, error);
            throw error;
          }
        };
      }
      if (typeof prop === "string" && prop.startsWith("___tracy_")) {
        return prop === "___tracy_get_time" ? () => 0n : () => 0;
      }
      if (typeof prop === "string" && prop.startsWith("three_tracy_")) {
        if (prop === "three_tracy_listen") return () => 1;
        if (prop === "three_tracy_accept") return () => -1;
        if (prop === "three_tracy_send") return () => -1;
        if (prop === "three_tracy_recv") return () => 0;
        if (prop === "three_tracy_has_data") return () => 0;
        if (prop === "three_tracy_close") return () => 0;
        return () => 0;
      }
      if (prop === "pthread_setname_np" || prop === "pthread_getname_np") {
        return () => 0;
      }
      return undefined;
    },
    has(target, prop) {
      return prop in target
        || (typeof prop === "string" && prop.startsWith("___tracy_"))
        || (typeof prop === "string" && prop.startsWith("three_tracy_"))
        || prop === "pthread_setname_np"
        || prop === "pthread_getname_np";
    },
  });
}

function defaultTracyBridgeUrl() {
  if (typeof location === "undefined") return "http://127.0.0.1:8011";
  const host = location.hostname || "127.0.0.1";
  return `${location.protocol === "https:" ? "https" : "http"}://${host}:8011`;
}

function createThreadWorker(wasmUrl, memory, net) {
  return new Promise((resolve, reject) => {
    const worker = new Worker(new URL("./thread-worker.js", import.meta.url), { type: "module" });
    let ready = false;
    const timer = setTimeout(() => {
      if (ready) return;
      worker.terminate();
      reject(new Error("thread-worker did not become ready in 15s"));
    }, 15000);

    worker.onmessage = (event) => {
      const data = event.data || {};
      if (data.type === "ready") {
        ready = true;
        clearTimeout(timer);
        resolve(worker);
      } else if (data.type === "started") {
        console.log(`three-web-runtime: wasm thread ${data.tid} started`);
      } else if (data.type === "error") {
        if (!ready) {
          clearTimeout(timer);
          reject(new Error(data.message || "thread-worker failed"));
        } else {
          console.error(`three-web-runtime: wasm thread ${data.tid} failed: ${data.message}`, data.stack);
        }
      }
    };
    worker.onerror = (event) => {
      const error = new Error(event.message || "thread-worker script error");
      if (!ready) {
        clearTimeout(timer);
        reject(error);
      } else {
        console.error("three-web-runtime: thread-worker error", error);
      }
    };
    worker.postMessage({ type: "init", wasmUrl, memory, net });
  });
}

/**
 * Create and start a three.cj browser application.
 *
 * @param {object} options
 * @param {string|URL} options.wasmUrl
 * @param {HTMLCanvasElement} [options.canvas]
 * @param {HTMLElement} [options.container]
 * @param {number} [options.width] logical width
 * @param {number} [options.height] logical height
 * @param {number} [options.pixelRatio] default devicePixelRatio capped at 2
 * @param {HTMLElement} [options.log] stdout target
 * @param {HTMLElement} [options.status] status target
 * @param {boolean} [options.audio] create/resume WebAudio (default true)
 * @param {string|false} [options.tracyBridgeUrl] local Tracy HTTP bridge
 */
export async function createThreeWebApp(options = {}) {
  if (!options.wasmUrl) throw new Error("createThreeWebApp: wasmUrl is required");
  if (typeof document === "undefined") throw new Error("createThreeWebApp: browser DOM is required");

  const container = options.container || document.body;
  const canvas = options.canvas || document.createElement("canvas");
  if (!options.canvas && !canvas.parentNode) container.appendChild(canvas);
  if (options.className) canvas.className = options.className;

  const size = canvasPixelSize(canvas, options);
  canvas.width = size.width;
  canvas.height = size.height;

  const state = {
    memoryProxy: null,
    logElement: options.log || document.getElementById("log"),
    statusElement: options.status || document.getElementById("status"),
  };
  let realMemory = null;
  let realExports = null;
  state.memoryProxy = new Proxy({}, {
    get(_target, prop) {
      if (!realMemory) throw new Error("three-web-runtime: wasm memory is not ready");
      const value = realMemory[prop];
      return typeof value === "function" ? value.bind(realMemory) : value;
    },
  });

  const wasiExportsProxy = new Proxy({}, {
    get(_target, prop) {
      if (prop === "_malloc" || prop === "malloc") {
        return (...args) => {
          if (!realExports) throw new Error("three-web-runtime: wasm exports are not ready");
          return realExports.three_host_malloc(...args);
        };
      }
      if (prop === "_free" || prop === "free") {
        return (...args) => {
          if (realExports) realExports.three_host_free(...args);
        };
      }
      return realExports ? realExports[prop] : undefined;
    },
  });

  let audioContext = options.audioContext || null;
  if (!audioContext && options.audio === true) {
    const Ctor = window.AudioContext || window.webkitAudioContext;
    if (Ctor) {
      try { audioContext = new Ctor(); } catch (_) { audioContext = null; }
    }
  }
  const resumeAudio = () => {
    if (audioContext && audioContext.state === "suspended" && audioContext.resume) {
      audioContext.resume().catch(() => {});
    }
  };
  if (options.audio === true || options.audioContext) {
    canvas.addEventListener("pointerdown", resumeAudio, { once: true });
    window.addEventListener("keydown", resumeAudio, { once: true });
  }

  const status = (text, kind) => {
    if (state.statusElement) state.statusElement.textContent = text;
    if (kind && document.body) document.body.dataset.status = kind;
  };

  // bgfx 的 dbgText 在 WASI/WebGL 桥下不出画面（字体纹理/内嵌调试着色器链路不可用），
  // 这里用 DOM 覆盖层承载同一套 dbgTextClear/dbgTextPrintf 语义，保证各测试的画面内文本可见。
  const debugTextPalette = [
    "#000000", "#a46534", "#069a4e", "#9a9806", "#0000cc", "#7b5075", "#00a0c4", "#cfd7d3",
    "#535755", "#cf9f72", "#34e28a", "#e2e234", "#2929ef", "#a87fad", "#4fe9fc", "#eceeee",
  ];
  const debugTextLayer = document.createElement("div");
  debugTextLayer.id = "three-debug-text";
  debugTextLayer.style.cssText =
    "position:fixed;left:0;top:0;pointer-events:none;z-index:20;white-space:pre;" +
    "font:16px/16px Consolas,'Cascadia Mono',monospace;text-shadow:0 0 2px rgba(0,0,0,0.9);";
  document.body.appendChild(debugTextLayer);
  const debugTextOrigin = () => {
    const rect = canvas.getBoundingClientRect();
    return { left: rect.left, top: rect.top };
  };
  const debugTextImports = {
    three_host_debug_text_clear: () => {
      debugTextLayer.replaceChildren();
      return 0;
    },
    three_host_debug_text_printf: (x, y, attr, textPtr) => {
      if (!realMemory || !textPtr) return 0;
      const bytes = new Uint8Array(realMemory.buffer);
      let end = textPtr;
      while (end < bytes.length && bytes[end] !== 0) end += 1;
      const copy = new Uint8Array(end - textPtr);
      copy.set(bytes.subarray(textPtr, end));
      const text = new TextDecoder().decode(copy);
      if (!text) return 0;
      const span = document.createElement("span");
      const origin = debugTextOrigin();
      span.style.position = "absolute";
      span.style.left = `${origin.left + Number(x) * 8}px`;
      span.style.top = `${origin.top + Number(y) * 16}px`;
      span.style.color = debugTextPalette[(Number(attr) & 0x0f) % 16];
      span.textContent = text;
      debugTextLayer.appendChild(span);
      return 0;
    },
  };

  status("loading wasm...");
  const resolvedWasmUrl = new URL(options.wasmUrl, document.baseURI).href;
  const response = await fetch(resolvedWasmUrl, { cache: "no-store" });
  if (!response.ok) {
    throw new Error(`fetch ${resolvedWasmUrl}: ${response.status} ${response.statusText}`);
  }
  const bytes = await response.arrayBuffer();
  const memLimits = readMemoryImportLimits(new Uint8Array(bytes));
  let importedMemory = false;
  if (memLimits) {
    if (memLimits.shared && (typeof SharedArrayBuffer === "undefined" || !globalThis.crossOriginIsolated)) {
      throw new Error("threaded wasm needs SharedArrayBuffer: serve the page with COOP/COEP headers");
    }
    const memoryOptions = { initial: memLimits.min, shared: memLimits.shared };
    if (memLimits.max !== null) memoryOptions.maximum = memLimits.max;
    realMemory = new WebAssembly.Memory(memoryOptions);
    importedMemory = true;
  }

  const tracyDisabled = typeof location !== "undefined"
    && new URLSearchParams(location.search).get("tracy") === "0";
  const tracyBridgeUrl = options.tracyBridgeUrl === false || tracyDisabled
    ? ""
    : (options.tracyBridgeUrl || defaultTracyBridgeUrl());

  // 网络桥 Worker：threaded 构建（共享内存）下把 WebSocket / fetch / Tracy TCP 委托到
  // 独立 Worker，主线程与 wasm pthread 通过 SharedArrayBuffer 控制区同步等待响应，使
  // TcpSocket 与 Tracy socket 严格阻塞。
  let netBridge = null;
  let netWorker = null;
  let nextNetSlot = 1;
  if (importedMemory && typeof SharedArrayBuffer !== "undefined"
      && realMemory.buffer instanceof SharedArrayBuffer) {
    const ctrl = createNetSharedControl();
    const channelName = "three-webnet-"
      + ((typeof crypto !== "undefined" && typeof crypto.randomUUID === "function")
        ? crypto.randomUUID()
        : `${Math.random().toString(36).slice(2)}-${Date.now().toString(36)}`);
    const worker = new Worker(new URL("./vendor/webnet_worker.js", import.meta.url), { type: "module" });
    const ready = new Promise((resolve, reject) => {
      worker.onmessage = (event) => {
        const data = event.data || {};
        if (data.type === "ready") resolve();
        else if (data.type === "error") reject(new Error(data.message || "webnet worker failed"));
      };
      worker.onerror = (event) => reject(new Error(event.message || "webnet worker error"));
    });
    worker.postMessage({ type: "init", memory: realMemory, ctrl, channelName, tracyBridgeUrl });
    await ready;
    netWorker = worker;
    netBridge = { ctrl, channelName };
  }
  const allocateNetSlot = () => {
    if (!netBridge) return null;
    return { ctrl: netBridge.ctrl, channelName: netBridge.channelName, slot: nextNetSlot++ };
  };

  let nextThreadId = 1;
  const MAX_THREAD_WORKERS = 4;
  const threadWorkers = [];
  const idleThreadWorkers = [];
  const busyThreadWorkers = new Set();
  const pendingThreadStarts = [];

  function spawnWasmThread(startArg) {
    const tid = nextThreadId++;
    const job = { tid, startArg };
    const worker = idleThreadWorkers.pop();
    if (worker) {
      busyThreadWorkers.add(worker);
      worker.postMessage({ type: "start", tid, startArg });
    } else {
      pendingThreadStarts.push(job);
    }
    return tid;
  }

  function pumpThreadWorkers() {
    while (pendingThreadStarts.length > 0 && idleThreadWorkers.length > 0) {
      const job = pendingThreadStarts.shift();
      const worker = idleThreadWorkers.pop();
      busyThreadWorkers.add(worker);
      worker.postMessage({ type: "start", tid: job.tid, startArg: job.startArg });
    }
  }

  function registerThreadWorker(worker) {
    threadWorkers.push(worker);
    idleThreadWorkers.push(worker);
    worker.addEventListener("message", (event) => {
      const data = event.data || {};
      if (data.type !== "finished" && data.type !== "error") return;
      if (data.type === "error") {
        console.error(`three-web-runtime: wasm thread ${data.tid} failed: ${data.message}`, data.stack);
      }
      busyThreadWorkers.delete(worker);
      if (!idleThreadWorkers.includes(worker)) idleThreadWorkers.push(worker);
      pumpThreadWorkers();
    });
  }

  if (importedMemory) {
    try {
      const pool = await Promise.all(
        Array.from({ length: MAX_THREAD_WORKERS }, () =>
          createThreadWorker(resolvedWasmUrl, realMemory, allocateNetSlot()))
      );
      for (const worker of pool) registerThreadWorker(worker);
      status("wasm threads ready");
    } catch (error) {
      console.warn("three-web-runtime: wasm thread worker unavailable; pthread fallback disabled", error);
    }
  }

  status("loading WebGL bridge...");
  const webgl = await createWebglRuntime({
    canvas,
    width: size.width,
    height: size.height,
    container,
    printErr: (line) => console.error("[webgl]", line),
  });

  const env = createTracyFallback({
    ...createWebwindowImports(state.memoryProxy, {
      canvas,
      container,
      manageCanvasStyle: false,
    }),
    ...createWebaudioImports(state.memoryProxy, { audioContext }),
    ...createWebnetImports(state.memoryProxy, wasiExportsProxy, netBridge
      ? { net: { ctrl: netBridge.ctrl, channelName: netBridge.channelName, slot: 0 } }
      : {}).env,
    ...webgl.imports,
    ...debugTextImports,
    dlclose: () => 0,
    three_base_host_park: () => { throw new Parked(); },
    ...(importedMemory ? { memory: realMemory } : {}),
  });

  const { instance } = await WebAssembly.instantiate(bytes, {
    wasi_snapshot_preview1: createWasiImports(state),
    wasi: { "thread-spawn": spawnWasmThread },
    env,
  });
  realExports = instance.exports;
  if (!realMemory) realMemory = instance.exports.memory;
  if (!realMemory) throw new Error("three-web-runtime: wasm module does not provide memory");
  if (typeof realExports.three_host_malloc !== "function" || typeof realExports.three_host_free !== "function") {
    throw new Error("three-web-runtime: wasm module must export three_host_malloc/three_host_free");
  }
  if (threadWorkers.length === 0) {
    try {
      const worker = await createThreadWorker(resolvedWasmUrl, realMemory, allocateNetSlot());
      registerThreadWorker(worker);
      status("wasm threads ready");
    } catch (error) {
      console.warn("three-web-runtime: wasm thread worker unavailable; pthread fallback disabled", error);
    }
  }
  webgl.bindMemory(realMemory, realExports.three_host_malloc, realExports.three_host_free);

  if (typeof realExports.three_host_call_ctors === "function") {
    try {
      realExports.three_host_call_ctors();
    } catch (error) {
      console.error("three-web-runtime: three_host_call_ctors failed", error);
      throw error;
    }
  } else {
    try {
      realExports._start();
    } catch (error) {
      if (!(error instanceof Parked) && !(error instanceof WasiExit && error.code === 0)) throw error;
    }
  }

  const api = {
    boot: realExports.three_app_boot || realExports.three_base_boot,
    frame: realExports.three_app_frame || realExports.three_base_frame,
    resize: realExports.three_app_resize || realExports.three_base_resize,
    shutdown: realExports.three_app_shutdown || realExports.three_base_shutdown,
  };
  if (typeof api.boot !== "function" || typeof api.frame !== "function") {
    throw new Error("three-web-runtime: missing three_app_boot/three_app_frame exports");
  }

  let current = { width: size.width, height: size.height };
  try {
    if (!api.boot(current.width, current.height)) {
      throw new Error("three-web-runtime: application boot failed");
    }
  } catch (error) {
    console.error("three-web-runtime: application boot failed", error);
    throw error;
  }

  let running = true;
  let rafId = 0;
  let last = performance.now();

  function frame(now) {
    if (!running) return;
    const dt = now - last;
    last = now;
    try {
      if (!api.frame(dt)) {
        running = false;
        status("stopped", "ok");
        return;
      }
    } catch (error) {
      running = false;
      status(`render error: ${error.message || error}`, "error");
      console.error(error);
      return;
    }
    rafId = requestAnimationFrame(frame);
  }

  function stop() {
    if (!running) return;
    running = false;
    cancelAnimationFrame(rafId);
    if (typeof api.shutdown === "function") {
      try { api.shutdown(); } catch (error) { console.error(error); }
    }
    for (const worker of threadWorkers) {
      try { worker.terminate(); } catch (error) { console.error(error); }
    }
    if (netWorker) {
      try { netWorker.terminate(); } catch (error) { console.error(error); }
      netWorker = null;
    }
    threadWorkers.length = 0;
    idleThreadWorkers.length = 0;
    busyThreadWorkers.clear();
  }

  function resize() {
    const next = canvasPixelSize(canvas, options);
    if (next.width === current.width && next.height === current.height) return;
    current = next;
    canvas.width = next.width;
    canvas.height = next.height;
    if (typeof api.resize === "function") api.resize(next.width, next.height);
  }

  window.addEventListener("resize", resize);
  window.addEventListener("beforeunload", stop);
  status("running", "ok");
  rafId = requestAnimationFrame(frame);

  return {
    canvas,
    instance,
    exports: realExports,
    audioContext,
    resumeAudio,
    stop,
  };
}
