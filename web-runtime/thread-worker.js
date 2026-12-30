/**
 * WASM pthread worker for the three.cj browser runtime.
 *
 * The main instance imports `wasi.thread-spawn`. The host creates this module
 * worker and calls the exported `wasi_thread_start(tid, start_arg)` entry from
 * the same shared WebAssembly memory. The worker only receives a shared memory
 * and a WASI shim; OpenGL/WebWindow/WebAudio calls belong to the main thread.
 */

import { createNetBridgeEnv } from "./vendor/net_client.js";

const decoder = new TextDecoder("utf-8");

class WasiExit extends Error {
  constructor(code) {
    super(`WASI worker exit ${code}`);
    this.code = code;
  }
}

function createWasiImports(memory) {
  const view = () => new DataView(memory.buffer);

  function writeStdout(fd, iovsPtr, iovsLen, nwrittenPtr) {
    const dv = view();
    let total = 0;
    let text = "";
    for (let i = 0; i < iovsLen; i++) {
      const base = iovsPtr + i * 8;
      const ptr = dv.getUint32(base, true);
      const len = dv.getUint32(base + 4, true);
      const copy = new Uint8Array(len);
      copy.set(new Uint8Array(memory.buffer, ptr, len));
      text += decoder.decode(copy);
      total += len;
    }
    dv.setUint32(nwrittenPtr, total, true);
    if (text.length) {
      if (fd === 2) console.error(text);
      else console.log(text);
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
      new Uint8Array(memory.buffer, statPtr, 24).fill(0);
      new Uint8Array(memory.buffer)[statPtr] = 2;
      return 0;
    },
    fd_fdstat_set_flags() { return 0; },
    fd_filestat_get(_fd, statPtr) {
      new Uint8Array(memory.buffer, statPtr, 64).fill(0);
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
    fd_write: writeStdout,
    fd_prestat_get() { return 8; },
    fd_prestat_dir_name() { return 8; },
    path_filestat_get() { return 44; },
    path_open() { return 8; },
    poll_oneoff(_inPtr, _outPtr, _nsubscriptions, neventsPtr) {
      view().setUint32(neventsPtr, 0, true);
      return 0;
    },
    random_get(bufPtr, bufLen) {
      const bytes = new Uint8Array(memory.buffer, bufPtr, bufLen);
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

/**
 * wasm pthread 的 env：网络与 Tracy socket 桥统一走 netEnv（经 net_client.js +
 * SharedArrayBuffer 同步到 webnet_worker.js），不再在 pthread worker 内做 XHR 轮询。
 */
function createEnv(memory, extra) {
  return new Proxy({ memory }, {
    get(target, property) {
      if (property === "memory") return memory;
      if (extra && property in extra) return extra[property];
      return () => 0;
    },
  });
}

let threadStart = null;

globalThis.onmessage = async (event) => {
  const data = event.data || {};
  if (data.type === "init") {
    try {
      if (!data.wasmUrl || !data.memory) {
        throw new Error("thread-worker: missing wasmUrl or memory");
      }
      const response = await fetch(data.wasmUrl, { cache: "no-store" });
      if (!response.ok) {
        throw new Error(`thread-worker: fetch ${response.status} ${response.statusText}`);
      }
      const bytes = await response.arrayBuffer();
      const module = await WebAssembly.compile(bytes);
      let wasmInstance = null;
      let netEnv = null;
      if (data.net) {
        netEnv = createNetBridgeEnv({
          ctrl: new Int32Array(data.net.ctrl),
          channelName: data.net.channelName,
          slot: data.net.slot | 0,
          malloc: (size) => {
            const exportsObj = wasmInstance && wasmInstance.exports;
            if (exportsObj && typeof exportsObj.three_host_malloc === "function") {
              return exportsObj.three_host_malloc(size);
            }
            return 0;
          },
          free: (ptr) => {
            const exportsObj = wasmInstance && wasmInstance.exports;
            if (exportsObj && typeof exportsObj.three_host_free === "function") {
              exportsObj.three_host_free(ptr);
            }
          },
        });
      }
      const instance = await WebAssembly.instantiate(module, {
        env: createEnv(data.memory, netEnv),
        wasi_snapshot_preview1: createWasiImports(data.memory),
        wasi: { "thread-spawn": () => 52 },
      });
      wasmInstance = instance;
      threadStart = instance.exports.wasi_thread_start;
      if (typeof threadStart !== "function") {
        throw new Error("thread-worker: wasi_thread_start export is missing");
      }
      globalThis.postMessage({ type: "ready" });
    } catch (error) {
      globalThis.postMessage({
        type: "error",
        tid: 0,
        message: String(error?.message || error),
        stack: error?.stack || "",
      });
      globalThis.close();
    }
    return;
  }

  if (data.type === "start") {
    try {
      globalThis.postMessage({ type: "started", tid: data.tid });
      threadStart(data.tid, data.startArg);
    } catch (error) {
      if (!(error instanceof WasiExit)) {
        globalThis.postMessage({
          type: "error",
          tid: data.tid,
          message: String(error?.message || error),
          stack: error?.stack || "",
        });
      }
    } finally {
      globalThis.postMessage({ type: "finished", tid: data.tid });
    }
  }
};
