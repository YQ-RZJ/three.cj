/**
 * @LICENSE
 * Copyright 2026 RaoZiJun
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *    http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 *
 * @file[zh-cn] WebWasm SDL3 的 wasm32-wasi 后端（宿主 JS 桥）
 * @brief[zh-cn] 用宿主 JS（three.cj-cxx/webwindow/webwindow.js）替代 SDL3
 * @explain[zh-cn]
 *   wasm32-wasi 下无法编译/链接 SDL3（SDL3 强依赖线程与原生窗口系统），
 *   窗口、输入、显示、剪贴板改由宿主 JS 提供。本文件只实现引擎**实际用到**的
 *   144 个 `SDL_*_cj` 包装（用 `@When[os == "WASI"]` 与原生实现互斥），
 *   因此 `three.window.*` / `three.core.*` / `three.audio.*` 的调用方代码零改动。
 *
 *   桥接契约（宿主必须提供这些 import，见 webwindow.js）：
 *   - `three_web_ticks_ns()`：单调时钟（纳秒，`performance.now()` 精度）；
 *   - `three_web_window_create(title, w, h, flags)`：返回窗口 id（>0），失败返回 0；
 *   - `three_web_window_cmd(op, win, a, b, c, s)`：窗口命令（op 见下方 WCMD_*）；
 *   - `three_web_window_query(op, win, msg)`：窗口查询（结果写入 WebMsg）；
 *   - `three_web_display_query(op, displayId, msg)`：显示器查询；
 *   - `three_web_event_poll(msg, textBuf, textCap, timeoutMs)`：事件泵，1=有事件；
 *   - `three_web_clipboard_cmd(op, s, buf, cap)`：剪贴板（1=写 2=读 3=有内容）；
 *   - `three_web_open_url(s)` / `three_web_message_box(title, message)`。
 *
 * @attention[wasm] 能力丢失（相对 SDL3 原生实现），调用方需自行降级：
 *   - **无线程**：`SDL_CreateThread*` 返回非空占位句柄但**不执行线程体**，
 *     互斥量/读写锁/条件变量/信号量为单线程语义（加锁即成功、条件变量立即返回）；
 *     引擎的 SThread 事件泵在 wasm 下不会运行，帧节奏需由宿主驱动；
 *   - **无阻塞**：`SDL_Delay*` 为空操作，`SDL_WaitEventTimeout` 忽略超时立即返回；
 *   - **无原生窗口句柄**：`SDL_GetWindowProperties` 恒返回 0，
 *     `SDL_GetWindowSurface` 恒返回 null（bgfx 在 wasm 下也只有 noop 渲染器）；
 *   - **手柄未接入**：枚举恒为空；
 *   - **文件系统写操作**（`SDL_CreateDirectory` / `RemovePath` / `RenamePath` /
 *     `CopyFile`）恒返回 false，资源加载需走宿主预置的内存文件系统；
 *   - **键盘映射**：只映射常用键（字母/数字/方向/功能键/修饰键），其余键码为 0。
 *
 * @file[en] WebWasm  SDL3 backend for wasm32-wasi backed by host JS
 * @brief[en] Replaces SDL3 with host JS imports (three.cj-cxx/webwindow/webwindow.js)
 * @explain[en] Implements only the 144 `SDL_*_cj` wrappers the engine actually uses,
 * mutually exclusive with the native implementations via `@When[os == "WASI"]`,
 * so call sites in three.window.* / three.core.* / three.audio.* stay unchanged.
 */

protected package three._vendor.sdl4cj.sdl

import std.core.*
import std.sync.*
import std.time.*
import std.collection.*

// =============================================================================
// 线程 / 同步原语状态（wasm32-wasi：基于 Cangjie std.sync + 宿主 wasi-threads 线程池）
// =============================================================================

@When[os == "WASI"]
private class _WasmThread {
    let fn: SDL_ThreadFunction
    let data: CPointer<Unit>
    var tid: Int64 = 0
    var future: Option<Future<Int32>> = None

    init(fn: SDL_ThreadFunction, data: CPointer<Unit>) {
        this.fn = fn
        this.data = data
    }
}

@When[os == "WASI"]
private class _WasmCond {
    let mtx: Mutex = Mutex()
    var cnd: Option<Condition> = None

    init() {
        mtx.lock()
        cnd = Some(mtx.condition())
        mtx.unlock()
    }

    func get(): Condition {
        return cnd.getOrThrow()
    }
}

@When[os == "WASI"]
private class _WasmSem {
    let mtx: Mutex = Mutex()
    var cnd: Option<Condition> = None
    var count: Int64

    init(initial: Int64) {
        this.count = initial
        mtx.lock()
        cnd = Some(mtx.condition())
        mtx.unlock()
    }

    func get(): Condition {
        return cnd.getOrThrow()
    }
}

@When[os == "WASI"]
private let _regMtx = Mutex()
@When[os == "WASI"]
private var _regSeq: Int64 = 0
@When[os == "WASI"]
private var _threadMap = HashMap<Int64, _WasmThread>()
@When[os == "WASI"]
private var _mutexMap = HashMap<Int64, Mutex>()
@When[os == "WASI"]
private var _condMap = HashMap<Int64, _WasmCond>()
@When[os == "WASI"]
private var _rwMap = HashMap<Int64, ReadWriteLock>()
@When[os == "WASI"]
private var _semMap = HashMap<Int64, _WasmSem>()

// =============================================================================
// 桥接层：宿主 JS 契约（ABI 与 three.cj-cxx/webwindow/webwindow.js 对齐）
// =============================================================================

/**
 * @brief[zh-cn] 宿主消息/查询结果（全 8 字节字段，避免对齐歧义）
 * @explain[zh-cn] 布局：kind@0, windowId@8, i1@16, i2@24, i3@32, i4@40,
 * f1@48, f2@56, f3@64, f4@72, f5@80, ts@88（共 96 字节）。
 * kind 取中性事件种类（与 webwindow.js 的 KIND 常量一致），
 * 由本文件翻译为 SDL_EVENT_* 并写入 SDL_Event 联合体。
 *
 * @brief[en] Host message / query result (all 8-byte fields to avoid alignment issues)
 */
@When[os == "WASI"]
@C
public struct WebMsg {
    /** @brief[zh-cn] 中性事件种类（0 表示仅作查询结果） */
    public var kind: Int64 = 0
    /** @brief[zh-cn] 窗口 id */
    public var windowId: Int64 = 0
    /** @brief[zh-cn] 整型参数 1 */
    public var i1: Int64 = 0
    /** @brief[zh-cn] 整型参数 2 */
    public var i2: Int64 = 0
    /** @brief[zh-cn] 整型参数 3 */
    public var i3: Int64 = 0
    /** @brief[zh-cn] 整型参数 4 */
    public var i4: Int64 = 0
    /** @brief[zh-cn] 浮点参数 1 */
    public var f1: Float64 = 0.0
    /** @brief[zh-cn] 浮点参数 2 */
    public var f2: Float64 = 0.0
    /** @brief[zh-cn] 浮点参数 3 */
    public var f3: Float64 = 0.0
    /** @brief[zh-cn] 浮点参数 4 */
    public var f4: Float64 = 0.0
    /** @brief[zh-cn] 浮点参数 5 */
    public var f5: Float64 = 0.0
    /** @brief[zh-cn] 时间戳（纳秒） */
    public var ts: Int64 = 0

    public init() {}
}

/** @brief[zh-cn] 单调时钟（纳秒） */
@When[os == "WASI"]
foreign func three_web_ticks_ns(): Int64

/** @brief[zh-cn] 创建窗口，返回窗口 id（>0），失败返回 0 */
@When[os == "WASI"]
foreign func three_web_window_create(title: CString, w: Int32, h: Int32, flags: Int64): Int64

/** @brief[zh-cn] 窗口命令（op 见 WCMD_*），返回 1 表示成功 */
@When[os == "WASI"]
foreign func three_web_window_cmd(op: Int32, win: Int64, a: Int64, b: Float64, c: Float64,
                                  s: CString): Int32

/** @brief[zh-cn] 窗口查询（op 见 WQRY_*），结果写入 msg */
@When[os == "WASI"]
foreign func three_web_window_query(op: Int32, win: Int64, msg: CPointer<WebMsg>): Int32

/** @brief[zh-cn] 显示器查询：1=主显示器 2=数量 3=边界 */
@When[os == "WASI"]
foreign func three_web_display_query(op: Int32, displayId: Int64, msg: CPointer<WebMsg>): Int32

/** @brief[zh-cn] 事件泵：1=取到事件（写入 msg），0=无事件 */
@When[os == "WASI"]
foreign func three_web_event_poll(msg: CPointer<WebMsg>, textBuf: CPointer<Int8>, textCap: Int32,
                                  timeoutMs: Int32): Int32

/** @brief[zh-cn] 剪贴板：1=写入 2=读取（返回长度） 3=是否有内容 */
@When[os == "WASI"]
foreign func three_web_clipboard_cmd(op: Int32, s: CString, buf: CPointer<Int8>, cap: Int32): Int32

/** @brief[zh-cn] 用浏览器打开链接 */
@When[os == "WASI"]
foreign func three_web_open_url(s: CString): Int32

/** @brief[zh-cn] 宿主消息框 */
@When[os == "WASI"]
foreign func three_web_message_box(title: CString, message: CString): Int32

// =============================================================================
// 常量：窗口命令 / 查询 op（与 webwindow.js 的 WCMD / WQRY 一致）
// =============================================================================

private const WCMD_SET_TITLE: Int32 = 1
private const WCMD_SET_POSITION: Int32 = 2
private const WCMD_SET_SIZE: Int32 = 3
private const WCMD_SET_RESIZABLE: Int32 = 4
private const WCMD_SHOW: Int32 = 5
private const WCMD_HIDE: Int32 = 6
private const WCMD_RAISE: Int32 = 7
private const WCMD_MAXIMIZE: Int32 = 8
private const WCMD_MINIMIZE: Int32 = 9
private const WCMD_RESTORE: Int32 = 10
private const WCMD_SET_MIN_SIZE: Int32 = 11
private const WCMD_SET_MAX_SIZE: Int32 = 12
private const WCMD_SET_FULLSCREEN: Int32 = 13
private const WCMD_SET_BORDERED: Int32 = 14
private const WCMD_SET_OPACITY: Int32 = 15
private const WCMD_SET_ALWAYS_ON_TOP: Int32 = 16
private const WCMD_SET_FOCUSABLE: Int32 = 17
private const WCMD_SET_MODAL: Int32 = 18
private const WCMD_SET_ASPECT: Int32 = 19
private const WCMD_SET_MOUSE_GRAB: Int32 = 20
private const WCMD_SET_KEYBOARD_GRAB: Int32 = 21
private const WCMD_WARP_MOUSE: Int32 = 22
private const WCMD_SET_RELATIVE_MOUSE: Int32 = 23
private const WCMD_SET_CURSOR: Int32 = 24
private const WCMD_SHOW_CURSOR: Int32 = 25
private const WCMD_HIDE_CURSOR: Int32 = 26
private const WCMD_DESTROY: Int32 = 27

private const WQRY_SIZE: Int32 = 1
private const WQRY_SIZE_IN_PIXELS: Int32 = 2
private const WQRY_POSITION: Int32 = 3
private const WQRY_MIN_SIZE: Int32 = 4
private const WQRY_MAX_SIZE: Int32 = 5
private const WQRY_ASPECT: Int32 = 6
private const WQRY_OPACITY: Int32 = 7
private const WQRY_MOUSE_GRAB: Int32 = 8
private const WQRY_KEYBOARD_GRAB: Int32 = 9
private const WQRY_DISPLAY_SCALE: Int32 = 10
private const WQRY_PIXEL_DENSITY: Int32 = 11
private const WQRY_SAFE_AREA: Int32 = 12
private const WQRY_PIXEL_FORMAT: Int32 = 13
private const WQRY_RELATIVE_MOUSE: Int32 = 14

// =============================================================================
// 内部状态与工具
// =============================================================================

/** @brief[zh-cn] 最近一次错误文本（SDL_GetError 用） */
@When[os == "WASI"]
private var _errCs: Option<CString> = None

/** @brief[zh-cn] 文本输入事件缓冲（SDL_TextInputEvent.text 需要稳定地址） */
@When[os == "WASI"]
private var _textBuf: CPointer<Int8> = CPointer<Int8>()

/** @brief[zh-cn] 剪贴板读取缓冲 */
@When[os == "WASI"]
private var _clipBuf: CPointer<Int8> = CPointer<Int8>()

/** @brief[zh-cn] 剪贴板文本（SDL_GetClipboardText 返回值需稳定地址） */
@When[os == "WASI"]
private var _clipCs: Option<CString> = None

/** @brief[zh-cn] 空 C 字符串（命令用不到的字符串参数） */
@When[os == "WASI"]
private var _emptyCs: Option<CString> = None

/** @brief[zh-cn] 光标是否可见（SDL_CursorVisible 用） */
@When[os == "WASI"]
private var _cursorVisible: Bool = true

/** @brief[zh-cn] 是否已初始化 */
@When[os == "WASI"]
private var _inited: Bool = false

/** @brief[zh-cn] 最近一次创建的窗口句柄（仅用于无窗口参数的光标命令） */
@When[os == "WASI"]
private var _activeWin: SDL_Window = CPointer<Unit>()

/**
 * @brief[zh-cn] 记录错误并返回 false（便于 `return _fail("...")`）
 */
/** @brief[zh-cn] 布尔转 1/0（Cangjie 无三元运算符，if 表达式在实参位需显式类型） */
@When[os == "WASI"]
private func _i64(v: Bool): Int64 {
    if (v) {
        return 1
    }
    return 0
}

@When[os == "WASI"]
private func _fail(msg: String): Bool {
    if (let Some(old) <- _errCs) {
        unsafe { LibC.free(old) }
    }
    _errCs = Some(unsafe { LibC.mallocCString(msg) })
    return false
}

@When[os == "WASI"]
private func _getError(): CString {
    if (let Some(p) <- _errCs) {
        return p
    }
    return unsafe { LibC.mallocCString("") }
}

@When[os == "WASI"]
private func _textBuffer(): CPointer<Int8> {
    if (_textBuf.isNull()) {
        _textBuf = unsafe { LibC.malloc<Int8>(count: 1024) }
    }
    return _textBuf
}

@When[os == "WASI"]
private func _clipBuffer(): CPointer<Int8> {
    if (_clipBuf.isNull()) {
        _clipBuf = unsafe { LibC.malloc<Int8>(count: 4096) }
    }
    return _clipBuf
}

@When[os == "WASI"]
private func _empty(): CString {
    if (let Some(p) <- _emptyCs) {
        return p
    }
    let p = unsafe { LibC.mallocCString("") }
    _emptyCs = Some(p)
    return p
}

/** @brief[zh-cn] 把 Int64 写入新分配的句柄（窗口/光标/线程句柄共用） */
@When[os == "WASI"]
private func _newHandle(v: Int64): CPointer<Unit> {
    let p = unsafe { LibC.malloc<Int64>() }
    unsafe { p.write(v) }
    return unsafe { CPointer<Unit>(p) }
}

/** @brief[zh-cn] 从句柄读回 Int64（空句柄返回 0） */
@When[os == "WASI"]
private func _handleValue(h: CPointer<Unit>): Int64 {
    if (h.isNull()) {
        return 0
    }
    return unsafe { CPointer<Int64>(h).read() }
}

@When[os == "WASI"]
private func _winId(win: SDL_Window): Int64 {
    return _handleValue(win)
}

/** @brief[zh-cn] 发一条窗口命令 */
@When[os == "WASI"]
private func _wcmd(op: Int32, win: SDL_Window, a: Int64, b: Float64, c: Float64,
                   s: CString): Bool {
    if (win.isNull()) {
        return false
    }
    let rc = unsafe { three_web_window_cmd(op, _winId(win), a, b, c, s) }
    return rc != 0
}

/** @brief[zh-cn] 执行一次窗口查询 */
@When[os == "WASI"]
private func _wq(op: Int32, win: SDL_Window): WebMsg {
    if (win.isNull()) {
        return WebMsg()
    }
    let arr = Array<WebMsg>(1, { _ => WebMsg() })
    let h = unsafe { acquireArrayRawData(arr) }
    unsafe { three_web_window_query(op, _winId(win), h.pointer) }
    unsafe { releaseArrayRawData(h) }
    return arr[0]
}

/** @brief[zh-cn] 执行一次显示器查询 */
@When[os == "WASI"]
private func _dq(op: Int32, displayId: UInt32): WebMsg {
    let arr = Array<WebMsg>(1, { _ => WebMsg() })
    let h = unsafe { acquireArrayRawData(arr) }
    unsafe { three_web_display_query(op, Int64(displayId), h.pointer) }
    unsafe { releaseArrayRawData(h) }
    return arr[0]
}

// =============================================================================
// SDL_Event 联合体写入（按 types.cj 中 @C 结构体的字段偏移）
// =============================================================================

@When[os == "WASI"]
private func _evU8(ev: CPointer<SDL_Event>, off: Int64, v: UInt8): Unit {
    unsafe { (CPointer<UInt8>(ev) + off).write(v) }
}

@When[os == "WASI"]
private func _evU16(ev: CPointer<SDL_Event>, off: Int64, v: UInt16): Unit {
    unsafe { CPointer<UInt16>(CPointer<UInt8>(ev) + off).write(v) }
}

@When[os == "WASI"]
private func _evU32(ev: CPointer<SDL_Event>, off: Int64, v: UInt32): Unit {
    unsafe { CPointer<UInt32>(CPointer<UInt8>(ev) + off).write(v) }
}

@When[os == "WASI"]
private func _evU64(ev: CPointer<SDL_Event>, off: Int64, v: UInt64): Unit {
    unsafe { CPointer<UInt64>(CPointer<UInt8>(ev) + off).write(v) }
}

@When[os == "WASI"]
private func _evI32(ev: CPointer<SDL_Event>, off: Int64, v: Int32): Unit {
    unsafe { CPointer<Int32>(CPointer<UInt8>(ev) + off).write(v) }
}

@When[os == "WASI"]
private func _evF32(ev: CPointer<SDL_Event>, off: Int64, v: Float32): Unit {
    unsafe { CPointer<Float32>(CPointer<UInt8>(ev) + off).write(v) }
}

@When[os == "WASI"]
private func _evPtr(ev: CPointer<SDL_Event>, off: Int64, v: CPointer<Int8>): Unit {
    unsafe { CPointer<CPointer<Int8>>(CPointer<UInt8>(ev) + off).write(v) }
}

/** @brief[zh-cn] 通用头部：type@0 + reserved@4 + timestamp@8 */
@When[os == "WASI"]
private func _evHead(ev: CPointer<SDL_Event>, t: UInt32, ts: UInt64): Unit {
    _evU32(ev, 0, t)
    _evU32(ev, 4, 0)
    _evU64(ev, 8, ts)
}

/** @brief[zh-cn] 窗口事件（SDL_WindowEvent） */
@When[os == "WASI"]
private func _evWindow(ev: CPointer<SDL_Event>, t: UInt32, ts: UInt64, wid: UInt32,
                       data1: Int32, data2: Int32): Unit {
    _evHead(ev, t, ts)
    _evU32(ev, 16, wid)
    _evI32(ev, 20, data1)
    _evI32(ev, 24, data2)
}

/** @brief[zh-cn] 中性 kind(2..14) 对应的 SDL 窗口事件类型（按 kind-2 索引） */
@When[os == "WASI"]
private let _WIN_EVENT_TYPES: Array<UInt32> = [
    SDL_EVENT_WINDOW_SHOWN, SDL_EVENT_WINDOW_HIDDEN, SDL_EVENT_WINDOW_RESIZED,
    SDL_EVENT_WINDOW_MOVED, SDL_EVENT_WINDOW_MINIMIZED, SDL_EVENT_WINDOW_MAXIMIZED,
    SDL_EVENT_WINDOW_RESTORED, SDL_EVENT_WINDOW_MOUSE_ENTER, SDL_EVENT_WINDOW_MOUSE_LEAVE,
    SDL_EVENT_WINDOW_FOCUS_GAINED, SDL_EVENT_WINDOW_FOCUS_LOST,
    SDL_EVENT_WINDOW_CLOSE_REQUESTED, SDL_EVENT_WINDOW_DESTROYED
]

/**
 * @brief[zh-cn] 把宿主的中性事件翻译为 SDL_Event
 * @param[zh-cn] ev 目标联合体（调用方已保证 128 字节可写）
 * m 宿主消息
 * textPtr 文本输入缓冲（kind=22 时有效）
 * @return[zh-cn] 是否产生了一个事件
 */
@When[os == "WASI"]
private func _buildEvent(ev: CPointer<SDL_Event>, m: WebMsg, textPtr: CPointer<Int8>): Bool {
    // 先整体清零，保证联合体未使用字段为 0（引擎按具体事件结构体读字段）
    unsafe { ev.write(SDL_Event()) }
    let ts = UInt64(m.ts)
    let wid = UInt32(m.windowId)
    let k = m.kind
    if (k == 1) {
        _evHead(ev, SDL_EVENT_QUIT, ts)
    } else if (k >= 2 && k <= 14) {
        _evWindow(ev, _WIN_EVENT_TYPES[k - 2], ts, wid, Int32(m.i1), Int32(m.i2))
    } else if (k == 20) {
        _evKey(ev, SDL_EVENT_KEY_DOWN, ts, wid, m, true)
    } else if (k == 21) {
        _evKey(ev, SDL_EVENT_KEY_UP, ts, wid, m, false)
    } else if (k == 22) {
        // 文本输入：type@0, ts@8, windowID@16, text@24(指针)
        _evHead(ev, SDL_EVENT_TEXT_INPUT, ts)
        _evU32(ev, 16, wid)
        _evPtr(ev, 24, textPtr)
    } else if (k == 30) {
        // 鼠标移动：state@24, x@28, y@32, xrel@36, yrel@40
        _evHead(ev, SDL_EVENT_MOUSE_MOTION, ts)
        _evU32(ev, 16, wid)
        _evU32(ev, 20, 0)
        _evU32(ev, 24, UInt32(m.i1))
        _evF32(ev, 28, Float32(m.f1))
        _evF32(ev, 32, Float32(m.f2))
        _evF32(ev, 36, Float32(m.f3))
        _evF32(ev, 40, Float32(m.f4))
    } else if (k == 31 || k == 32) {
        // 鼠标按键：button@24(u8), down@25(u8), clicks@26, x@28, y@32
        let down = k == 31
        if (down) {
            _evHead(ev, SDL_EVENT_MOUSE_BUTTON_DOWN, ts)
        } else {
            _evHead(ev, SDL_EVENT_MOUSE_BUTTON_UP, ts)
        }
        _evU32(ev, 16, wid)
        _evU32(ev, 20, 0)
        _evU8(ev, 24, UInt8(m.i1))
        _evU8(ev, 25, UInt8(_i64(down)))
        _evU8(ev, 26, 1)
        _evU8(ev, 27, 0)
        _evF32(ev, 28, Float32(m.f1))
        _evF32(ev, 32, Float32(m.f2))
    } else if (k == 33) {
        // 滚轮：x@24, y@28, direction@32
        _evHead(ev, SDL_EVENT_MOUSE_WHEEL, ts)
        _evU32(ev, 16, wid)
        _evU32(ev, 20, 0)
        _evF32(ev, 24, Float32(m.f1))
        _evF32(ev, 28, Float32(m.f2))
        _evU32(ev, 32, 0)
        _evF32(ev, 36, Float32(m.f1))
        _evF32(ev, 40, Float32(m.f2))
        _evF32(ev, 44, 0.0)
        _evF32(ev, 48, 0.0)
    } else if (k == 40) {
        _evFinger(ev, SDL_EVENT_FINGER_DOWN, ts, wid, m)
    } else if (k == 41) {
        _evFinger(ev, SDL_EVENT_FINGER_UP, ts, wid, m)
    } else if (k == 42) {
        _evFinger(ev, SDL_EVENT_FINGER_MOTION, ts, wid, m)
    } else {
        return false
    }
    return true
}

/** @brief[zh-cn] 按键事件：which@20, scancode@24, key@28, mod@32(u16), raw@34(u16),
 * down@36(u8), repeat@37(u8) */
@When[os == "WASI"]
private func _evKey(ev: CPointer<SDL_Event>, t: UInt32, ts: UInt64, wid: UInt32, m: WebMsg,
                    down: Bool): Unit {
    _evHead(ev, t, ts)
    _evU32(ev, 16, wid)
    _evU32(ev, 20, 0)
    _evU32(ev, 24, UInt32(m.i1))
    _evU32(ev, 28, UInt32(m.i2))
    _evU16(ev, 32, UInt16(m.i3))
    _evU16(ev, 34, 0)
    _evU8(ev, 36, UInt8(_i64(down)))
    _evU8(ev, 37, 0)
}

/** @brief[zh-cn] 触摸事件：touchID@16(u64), fingerID@24(u64), x@32, y@36, dx@40, dy@44,
 * pressure@48, windowID@52 */
@When[os == "WASI"]
private func _evFinger(ev: CPointer<SDL_Event>, t: UInt32, ts: UInt64, wid: UInt32,
                       m: WebMsg): Unit {
    _evHead(ev, t, ts)
    _evU64(ev, 16, UInt64(m.windowId))
    _evU64(ev, 24, UInt64(m.i1))
    _evF32(ev, 32, Float32(m.f1))
    _evF32(ev, 36, Float32(m.f2))
    _evF32(ev, 40, Float32(m.f3))
    _evF32(ev, 44, Float32(m.f4))
    _evF32(ev, 48, Float32(m.f5))
    _evU32(ev, 52, wid)
}

/** @brief[zh-cn] 事件泵（PollEvent / WaitEventTimeout 共用） */
@When[os == "WASI"]
private func _poll(ev: CPointer<SDL_Event>, timeoutMS: Int32): Bool {
    let arr = Array<WebMsg>(1, { _ => WebMsg() })
    let h = unsafe { acquireArrayRawData(arr) }
    let text = _textBuffer()
    let rc = unsafe { three_web_event_poll(h.pointer, text, 1024, timeoutMS) }
    unsafe { releaseArrayRawData(h) }
    if (rc == 0) {
        return false
    }
    if (ev.isNull()) {
        return true
    }
    return _buildEvent(ev, arr[0], text)
}

// =============================================================================
// 初始化 / 定时器
// =============================================================================

/** @brief[zh-cn] 初始化（wasm 下无子系统可初始化，恒成功） */
@When[os == "WASI"]
public func SDL_Init_cj(flags: UInt32): Bool {
    _inited = true
    return true
}

/** @brief[zh-cn] 退出（wasm 下无资源需回收） */
@When[os == "WASI"]
public func SDL_Quit_cj(): Unit {
    _inited = false
}

/** @brief[zh-cn] 最近一次错误文本 */
@When[os == "WASI"]
public func SDL_GetError_cj(): CString {
    return _getError()
}

/** @brief[zh-cn] 毫秒级单调时钟 */
@When[os == "WASI"]
public func SDL_GetTicks_cj(): UInt64 {
    return UInt64(unsafe { three_web_ticks_ns() } / 1_000_000)
}

/** @brief[zh-cn] 纳秒级单调时钟 */
@When[os == "WASI"]
public func SDL_GetTicksNS_cj(): UInt64 {
    return UInt64(unsafe { three_web_ticks_ns() })
}

/** @brief[zh-cn] 性能计数器（纳秒时钟） */
@When[os == "WASI"]
public func SDL_GetPerformanceCounter_cj(): UInt64 {
    return UInt64(unsafe { three_web_ticks_ns() })
}

/** @brief[zh-cn] 性能计数器频率（纳秒时钟固定 1e9） */
@When[os == "WASI"]
public func SDL_GetPerformanceFrequency_cj(): UInt64 {
    return 1_000_000_000
}

/**
 * @brief[zh-cn] 延时
 * @note[wasm] 使用 std.time.sleep 真正等待；浏览器主线程上会忙等（宿主驱动帧时不会走这里）
 */
@When[os == "WASI"]
public func SDL_Delay_cj(ms: UInt32): Unit {
    if (ms > 0) {
        sleep(Duration.millisecond * Int64(ms))
    }
}

/**
 * @brief[zh-cn] 纳秒延时
 */
@When[os == "WASI"]
public func SDL_DelayNS_cj(ns: UInt64): Unit {
    if (ns > 0) {
        sleep(Duration.nanosecond * Int64(ns))
    }
}

// =============================================================================
// 属性集合（wasm 下最小实现：仅保存线程创建所需属性）
// =============================================================================

@When[os == "WASI"]
private class _WasmProps {
    var entry: Option<CPointer<Unit>> = None
    var userdata: Option<CPointer<Unit>> = None
    var stackSize: Int64 = 0
    var name: Option<String> = None
}

@When[os == "WASI"]
private var _propSeq: UInt32 = 0
@When[os == "WASI"]
private var _propMap = HashMap<UInt32, _WasmProps>()

@When[os == "WASI"]
public func SDL_CreateProperties_cj(): UInt32 {
    _regMtx.lock()
    _propSeq += 1
    let id = _propSeq
    _propMap.add(id, _WasmProps())
    _regMtx.unlock()
    return id
}

@When[os == "WASI"]
public func SDL_SetStringProperty_cj(props: UInt32, name: CString, value: CString): Bool {
    if (name.isNull() || value.isNull()) {
        return false
    }
    let key = unsafe { name.toString() }
    let val = unsafe { value.toString() }
    _regMtx.lock()
    let p = _propMap.get(props)
    var ok = false
    if (let Some(pr) <- p) {
        if (key == "SDL.thread.create.name") {
            pr.name = Some(val)
        }
        ok = true
    }
    _regMtx.unlock()
    return ok
}

@When[os == "WASI"]
public func SDL_SetNumberProperty_cj(props: UInt32, name: CString, value: Int64): Bool {
    if (name.isNull()) {
        return false
    }
    let key = unsafe { name.toString() }
    _regMtx.lock()
    let p = _propMap.get(props)
    var ok = false
    if (let Some(pr) <- p) {
        if (key == "SDL.thread.create.stacksize") {
            pr.stackSize = value
        }
        ok = true
    }
    _regMtx.unlock()
    return ok
}

@When[os == "WASI"]
public func SDL_SetPointerProperty_cj(props: UInt32, name: CString, value: CPointer<Unit>): Bool {
    if (name.isNull()) {
        return false
    }
    let key = unsafe { name.toString() }
    _regMtx.lock()
    let p = _propMap.get(props)
    var ok = false
    if (let Some(pr) <- p) {
        if (key == "SDL.thread.create.entry_function") {
            pr.entry = Some(value)
        } else if (key == "SDL.thread.create.userdata") {
            pr.userdata = Some(value)
        }
        ok = true
    }
    _regMtx.unlock()
    return ok
}

@When[os == "WASI"]
public func SDL_GetNumberProperty_cj(props: UInt32, name: CString, default_value: Int64): Int64 {
    if (name.isNull()) {
        return default_value
    }
    let key = unsafe { name.toString() }
    _regMtx.lock()
    let p = _propMap.get(props)
    var out = default_value
    if (let Some(pr) <- p) {
        if (key == "SDL.thread.create.stacksize") {
            out = pr.stackSize
        }
    }
    _regMtx.unlock()
    return out
}

@When[os == "WASI"]
public func SDL_GetPointerProperty_cj(props: UInt32, name: CString,
                                      default_value: CPointer<Unit>): CPointer<Unit> {
    if (name.isNull()) {
        return default_value
    }
    let key = unsafe { name.toString() }
    _regMtx.lock()
    let p = _propMap.get(props)
    var out = default_value
    if (let Some(pr) <- p) {
        if (key == "SDL.thread.create.entry_function") {
            if (let Some(e) <- pr.entry) {
                out = e
            }
        } else if (key == "SDL.thread.create.userdata") {
            if (let Some(u) <- pr.userdata) {
                out = u
            }
        }
    }
    _regMtx.unlock()
    return out
}

@When[os == "WASI"]
public func SDL_DestroyProperties_cj(props: UInt32): Unit {
    _regMtx.lock()
    _propMap.remove(props)
    _regMtx.unlock()
}

/**
 * @brief[zh-cn] 窗口属性集合
 * @attention[wasm] 恒返回 0：DOM canvas 没有原生句柄可暴露给 bgfx
 */
@When[os == "WASI"]
public func SDL_GetWindowProperties_cj(window: SDL_Window): UInt32 {
    return 0
}

// =============================================================================
// 显示器
// =============================================================================

/** @brief[zh-cn] 枚举显示器（wasm 下固定一个主显示器） */
@When[os == "WASI"]
public func SDL_GetDisplays_cj(count: CPointer<Int32>): CPointer<UInt32> {
    let p = unsafe { LibC.malloc<UInt32>(count: 1) }
    unsafe { p.write(1u32) }
    if (!count.isNull()) {
        unsafe { count.write(1) }
    }
    return p
}

@When[os == "WASI"]
public func SDL_GetPrimaryDisplay_cj(): UInt32 {
    return 1
}

/** @brief[zh-cn] 显示器边界（SDL_Rect：x@0 y@4 w@8 h@12） */
@When[os == "WASI"]
public func SDL_GetDisplayBounds_cj(displayID: UInt32, rect: CPointer<SDL_Rect>): Bool {
    let m = _dq(3, displayID)
    if (!rect.isNull()) {
        let p = CPointer<Int32>(rect)
        unsafe {
            p.write(Int32(m.i1))
            (p + 1).write(Int32(m.i2))
            (p + 2).write(Int32(m.i3))
            (p + 3).write(Int32(m.i4))
        }
    }
    return true
}

/** @brief[zh-cn] 显示器名称（wasm 下固定字符串） */
@When[os == "WASI"]
public func SDL_GetDisplayName_cj(displayID: UInt32): CString {
    return unsafe { LibC.mallocCString("Web Display") }
}

// =============================================================================
// 窗口
// =============================================================================

/** @brief[zh-cn] 创建窗口（DOM canvas） */
@When[os == "WASI"]
public func SDL_CreateWindow_cj(title: CString, w: Int32, h: Int32, flags: UInt64): SDL_Window {
    let id = unsafe { three_web_window_create(title, w, h, Int64(flags)) }
    if (id <= 0) {
        _fail("wasm: window creation failed (host JS bridge unavailable)")
        return CPointer<Unit>()
    }
    let handle = _newHandle(id)
    // 记录活动窗口：SDL_SetCursor / SDL_ShowCursor 等命令没有窗口参数
    _activeWin = handle
    return handle
}

@When[os == "WASI"]
public func SDL_GetWindowID_cj(window: SDL_Window): UInt32 {
    return UInt32(_winId(window))
}

@When[os == "WASI"]
public func SDL_SetWindowTitle_cj(window: SDL_Window, title: CString): Bool {
    return _wcmd(WCMD_SET_TITLE, window, 0, 0.0, 0.0, title)
}

@When[os == "WASI"]
public func SDL_SetWindowPosition_cj(window: SDL_Window, x: Int32, y: Int32): Bool {
    return _wcmd(WCMD_SET_POSITION, window, Int64(x), Float64(y), 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_SetWindowSize_cj(window: SDL_Window, w: Int32, h: Int32): Bool {
    return _wcmd(WCMD_SET_SIZE, window, Int64(w), Float64(h), 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_SetWindowResizable_cj(window: SDL_Window, resizable: Bool): Bool {
    return _wcmd(WCMD_SET_RESIZABLE, window, _i64(resizable), 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_GetWindowPosition_cj(window: SDL_Window, x: CPointer<Int32>,
                                     y: CPointer<Int32>): Bool {
    let m = _wq(WQRY_POSITION, window)
    if (!x.isNull()) {
        unsafe { x.write(Int32(m.i1)) }
    }
    if (!y.isNull()) {
        unsafe { y.write(Int32(m.i2)) }
    }
    return true
}

@When[os == "WASI"]
public func SDL_GetWindowSize_cj(window: SDL_Window, w: CPointer<Int32>,
                                 h: CPointer<Int32>): Bool {
    let m = _wq(WQRY_SIZE, window)
    if (!w.isNull()) {
        unsafe { w.write(Int32(m.i1)) }
    }
    if (!h.isNull()) {
        unsafe { h.write(Int32(m.i2)) }
    }
    return true
}

@When[os == "WASI"]
public func SDL_GetWindowSizeInPixels_cj(window: SDL_Window, w: CPointer<Int32>,
                                         h: CPointer<Int32>): Bool {
    let m = _wq(WQRY_SIZE_IN_PIXELS, window)
    if (!w.isNull()) {
        unsafe { w.write(Int32(m.i1)) }
    }
    if (!h.isNull()) {
        unsafe { h.write(Int32(m.i2)) }
    }
    return true
}

@When[os == "WASI"]
public func SDL_ShowWindow_cj(window: SDL_Window): Bool {
    return _wcmd(WCMD_SHOW, window, 0, 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_HideWindow_cj(window: SDL_Window): Bool {
    return _wcmd(WCMD_HIDE, window, 0, 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_RaiseWindow_cj(window: SDL_Window): Bool {
    return _wcmd(WCMD_RAISE, window, 0, 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_MaximizeWindow_cj(window: SDL_Window): Bool {
    return _wcmd(WCMD_MAXIMIZE, window, 0, 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_MinimizeWindow_cj(window: SDL_Window): Bool {
    return _wcmd(WCMD_MINIMIZE, window, 0, 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_RestoreWindow_cj(window: SDL_Window): Bool {
    return _wcmd(WCMD_RESTORE, window, 0, 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_DestroyWindow_cj(window: SDL_Window): Unit {
    if (!window.isNull()) {
        _wcmd(WCMD_DESTROY, window, 0, 0.0, 0.0, _empty())
        if (_winId(_activeWin) == _winId(window)) {
            _activeWin = CPointer<Unit>()
        }
        unsafe { LibC.free(CPointer<Int64>(window)) }
    }
}

@When[os == "WASI"]
public func SDL_SetWindowMinimumSize_cj(window: SDL_Window, min_w: Int32, min_h: Int32): Bool {
    return _wcmd(WCMD_SET_MIN_SIZE, window, Int64(min_w), Float64(min_h), 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_GetWindowMinimumSize_cj(window: SDL_Window, min_w: CPointer<Int32>,
                                        min_h: CPointer<Int32>): Bool {
    let m = _wq(WQRY_MIN_SIZE, window)
    if (!min_w.isNull()) {
        unsafe { min_w.write(Int32(m.i1)) }
    }
    if (!min_h.isNull()) {
        unsafe { min_h.write(Int32(m.i2)) }
    }
    return true
}

@When[os == "WASI"]
public func SDL_SetWindowMaximumSize_cj(window: SDL_Window, max_w: Int32, max_h: Int32): Bool {
    return _wcmd(WCMD_SET_MAX_SIZE, window, Int64(max_w), Float64(max_h), 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_GetWindowMaximumSize_cj(window: SDL_Window, max_w: CPointer<Int32>,
                                        max_h: CPointer<Int32>): Bool {
    let m = _wq(WQRY_MAX_SIZE, window)
    if (!max_w.isNull()) {
        unsafe { max_w.write(Int32(m.i1)) }
    }
    if (!max_h.isNull()) {
        unsafe { max_h.write(Int32(m.i2)) }
    }
    return true
}

@When[os == "WASI"]
public func SDL_SetWindowFullscreen_cj(window: SDL_Window, fullscreen: Bool): Bool {
    return _wcmd(WCMD_SET_FULLSCREEN, window, _i64(fullscreen), 0.0, 0.0,
        _empty())
}

@When[os == "WASI"]
public func SDL_SetWindowBordered_cj(window: SDL_Window, bordered: Bool): Bool {
    return _wcmd(WCMD_SET_BORDERED, window, _i64(bordered), 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_SetWindowOpacity_cj(window: SDL_Window, opacity: Float32): Bool {
    return _wcmd(WCMD_SET_OPACITY, window, 0, Float64(opacity), 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_GetWindowOpacity_cj(window: SDL_Window, out_opacity: CPointer<Float32>): Bool {
    let m = _wq(WQRY_OPACITY, window)
    if (!out_opacity.isNull()) {
        unsafe { out_opacity.write(Float32(m.f1)) }
    }
    return true
}

@When[os == "WASI"]
public func SDL_SetWindowAlwaysOnTop_cj(window: SDL_Window, on_top: Bool): Bool {
    return _wcmd(WCMD_SET_ALWAYS_ON_TOP, window, _i64(on_top), 0.0, 0.0,
        _empty())
}

@When[os == "WASI"]
public func SDL_SetWindowFocusable_cj(window: SDL_Window, focusable: Bool): Bool {
    return _wcmd(WCMD_SET_FOCUSABLE, window, _i64(focusable), 0.0, 0.0,
        _empty())
}

/**
 * @brief[zh-cn] 设置窗口模态
 * @attention[wasm] DOM 无模态窗口语义，命令被宿主忽略
 */
@When[os == "WASI"]
public func SDL_SetWindowModal_cj(window: SDL_Window, modal: Bool): Bool {
    return _wcmd(WCMD_SET_MODAL, window, _i64(modal), 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_SetWindowAspectRatio_cj(window: SDL_Window, min_aspect: Float32,
                                        max_aspect: Float32): Bool {
    return _wcmd(WCMD_SET_ASPECT, window, 0, Float64(min_aspect), Float64(max_aspect), _empty())
}

@When[os == "WASI"]
public func SDL_GetWindowAspectRatio_cj(window: SDL_Window, min_aspect: CPointer<Float32>,
                                        max_aspect: CPointer<Float32>): Bool {
    let m = _wq(WQRY_ASPECT, window)
    if (!min_aspect.isNull()) {
        unsafe { min_aspect.write(Float32(m.f1)) }
    }
    if (!max_aspect.isNull()) {
        unsafe { max_aspect.write(Float32(m.f2)) }
    }
    return true
}

@When[os == "WASI"]
public func SDL_SetWindowMouseGrab_cj(window: SDL_Window, grabbed: Bool): Bool {
    return _wcmd(WCMD_SET_MOUSE_GRAB, window, _i64(grabbed), 0.0, 0.0, _empty())
}

@When[os == "WASI"]
public func SDL_GetWindowMouseGrab_cj(window: SDL_Window): Bool {
    return _wq(WQRY_MOUSE_GRAB, window).i1 != 0
}

@When[os == "WASI"]
public func SDL_SetWindowKeyboardGrab_cj(window: SDL_Window, grabbed: Bool): Bool {
    return _wcmd(WCMD_SET_KEYBOARD_GRAB, window, _i64(grabbed), 0.0, 0.0,
        _empty())
}

@When[os == "WASI"]
public func SDL_GetWindowKeyboardGrab_cj(window: SDL_Window): Bool {
    return _wq(WQRY_KEYBOARD_GRAB, window).i1 != 0
}

@When[os == "WASI"]
public func SDL_GetWindowDisplayScale_cj(window: SDL_Window): Float32 {
    return Float32(_wq(WQRY_DISPLAY_SCALE, window).f1)
}

/** @brief[zh-cn] 窗口像素密度（wasm 下等于宿主 devicePixelRatio） */
@When[os == "WASI"]
public func SDL_GetWindowPixelDensity_cj(window: SDL_Window): Float32 {
    return Float32(_wq(WQRY_PIXEL_DENSITY, window).f1)
}

/**
 * @brief[zh-cn] 窗口像素格式
 * @attention[wasm] 恒返回 0：wasm 下窗口不是 SDL_Surface，无像素格式概念
 */
@When[os == "WASI"]
public func SDL_GetWindowPixelFormat_cj(window: SDL_Window): UInt32 {
    return 0
}

@When[os == "WASI"]
public func SDL_GetWindowSafeArea_cj(window: SDL_Window, rect: CPointer<SDL_Rect>): Bool {
    let m = _wq(WQRY_SAFE_AREA, window)
    if (!rect.isNull()) {
        let p = CPointer<Int32>(rect)
        unsafe {
            p.write(Int32(m.i1))
            (p + 1).write(Int32(m.i2))
            (p + 2).write(Int32(m.i3))
            (p + 3).write(Int32(m.i4))
        }
    }
    return true
}

/**
 * @brief[zh-cn] 窗口表面
 * @attention[wasm] 恒返回 null：DOM canvas 不是 SDL_Surface，软件渲染路径不可用
 */
@When[os == "WASI"]
public func SDL_GetWindowSurface_cj(window: SDL_Window): SDL_Surface {
    return CPointer<Unit>()
}

/** @brief[zh-cn] 取一个事件（不阻塞） */
@When[os == "WASI"]
public func SDL_PollEvent_cj(event: CPointer<SDL_Event>): Bool {
    return _poll(event, 0)
}

/**
 * @brief[zh-cn] 等待事件
 * @attention[wasm] 忽略 timeoutMS，无事件时立即返回 false（不阻塞宿主线程）
 */
@When[os == "WASI"]
public func SDL_WaitEventTimeout_cj(event: CPointer<SDL_Event>, timeoutMS: Int32): Bool {
    return _poll(event, timeoutMS)
}

/**
 * @brief[zh-cn] 把鼠标移到窗口内坐标
 * @attention[wasm] 空操作：浏览器不允许脚本移动系统指针
 */
@When[os == "WASI"]
public func SDL_WarpMouseInWindow_cj(window: SDL_Window, x: Float32, y: Float32): Unit {
    _wcmd(WCMD_WARP_MOUSE, window, 0, Float64(x), Float64(y), _empty())
}

@When[os == "WASI"]
public func SDL_SetWindowRelativeMouseMode_cj(window: SDL_Window, enabled: Bool): Bool {
    return _wcmd(WCMD_SET_RELATIVE_MOUSE, window, _i64(enabled), 0.0, 0.0,
        _empty())
}

@When[os == "WASI"]
public func SDL_GetWindowRelativeMouseMode_cj(window: SDL_Window): Bool {
    return _wq(WQRY_RELATIVE_MOUSE, window).i1 != 0
}

// =============================================================================
// 光标（DOM cursor）
// =============================================================================

/** @brief[zh-cn] SDL_SystemCursor -> CSS cursor 名称 */
@When[os == "WASI"]
private func _cursorCss(id: UInt32): String {
    match (id) {
        case 1 => return "default"
        case 2 => return "text"
        case 3 => return "wait"
        case 4 => return "crosshair"
        case 5 => return "progress"
        case 6 => return "nwse-resize"
        case 7 => return "nesw-resize"
        case 8 => return "ew-resize"
        case 9 => return "ns-resize"
        case 10 => return "move"
        case 11 => return "not-allowed"
        case 12 => return "pointer"
        case _ => return "default"
    }
    return "default"
}

@When[os == "WASI"]
public func SDL_CreateSystemCursor_cj(id: UInt32): SDL_Cursor {
    return _newHandle(Int64(id))
}

@When[os == "WASI"]
public func SDL_SetCursor_cj(cursor: SDL_Cursor): Bool {
    if (cursor.isNull()) {
        return false
    }
    let css = _cursorCss(UInt32(_handleValue(cursor)))
    let cs = unsafe { LibC.mallocCString(css) }
    let ok = _wcmd(WCMD_SET_CURSOR, _activeWindow(), 0, 0.0, 0.0, cs)
    unsafe { LibC.free(cs) }
    return ok
}

@When[os == "WASI"]
public func SDL_DestroyCursor_cj(cursor: SDL_Cursor): Unit {
    if (!cursor.isNull()) {
        unsafe { LibC.free(CPointer<Int64>(cursor)) }
    }
}

@When[os == "WASI"]
public func SDL_ShowCursor_cj(): Bool {
    _cursorVisible = true
    _wcmd(WCMD_SHOW_CURSOR, _activeWindow(), 0, 0.0, 0.0, _empty())
    return true
}

@When[os == "WASI"]
public func SDL_HideCursor_cj(): Bool {
    _cursorVisible = false
    _wcmd(WCMD_HIDE_CURSOR, _activeWindow(), 0, 0.0, 0.0, _empty())
    return true
}

@When[os == "WASI"]
public func SDL_CursorVisible_cj(): Bool {
    return _cursorVisible
}

// =============================================================================
// 手柄（浏览器 Gamepad API 尚未接入）
// =============================================================================

/**
 * @brief[zh-cn] 枚举手柄
 * @attention[wasm] 恒返回空数组：Gamepad API 尚未接入（宿主可后续补全）
 */
@When[os == "WASI"]
public func SDL_GetGamepads_cj(count: CPointer<Int32>): CPointer<UInt32> {
    if (!count.isNull()) {
        unsafe { count.write(0) }
    }
    return CPointer<UInt32>()
}

@When[os == "WASI"]
public func SDL_OpenGamepad_cj(instance_id: UInt32): SDL_Gamepad {
    return CPointer<Unit>()
}

@When[os == "WASI"]
public func SDL_GetGamepadName_cj(gamepad: SDL_Gamepad): CString {
    return _empty()
}

@When[os == "WASI"]
public func SDL_GamepadConnected_cj(gamepad: SDL_Gamepad): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_GetGamepadAxis_cj(gamepad: SDL_Gamepad, axis: UInt32): Int16 {
    return 0
}

@When[os == "WASI"]
public func SDL_GetGamepadButton_cj(gamepad: SDL_Gamepad, button: UInt32): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_CloseGamepad_cj(gamepad: SDL_Gamepad): Unit {
}

// =============================================================================
// 系统信息 / 剪贴板 / 路径 / 日期
// =============================================================================

/**
 * @brief[zh-cn] 逻辑 CPU 核心数
 * @attention[wasm] 固定 1：wasm32-wasi 无线程，宿主的 hardwareConcurrency 不可用
 */
@When[os == "WASI"]
public func SDL_GetNumLogicalCPUCores_cj(): Int32 {
    return 1
}

@When[os == "WASI"]
public func SDL_GetCPUCacheLineSize_cj(): Int32 {
    return 64
}

@When[os == "WASI"]
public func SDL_HasAltiVec_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasMMX_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasSSE_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasSSE2_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasSSE3_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasSSE41_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasSSE42_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasAVX_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasAVX2_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasAVX512F_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasARMSIMD_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasNEON_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasSVE2_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasLSX_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_HasLASX_cj(): Bool {
    return false
}

@When[os == "WASI"]
public func SDL_GetSystemRAM_cj(): Int32 {
    return 512
}

@When[os == "WASI"]
public func SDL_GetSIMDAlignment_cj(): UIntNative {
    return 16
}

@When[os == "WASI"]
public func SDL_GetSystemPageSize_cj(): Int32 {
    return 65536
}

/**
 * @brief[zh-cn] 电源状态
 * @attention[wasm] 恒返回 SDL_POWERSTATE_UNKNOWN，秒数/百分比写 -1
 */
@When[os == "WASI"]
public func SDL_GetPowerInfo_cj(seconds: CPointer<Int32>, percent: CPointer<Int32>): UInt32 {
    if (!seconds.isNull()) {
        unsafe { seconds.write(-1) }
    }
    if (!percent.isNull()) {
        unsafe { percent.write(-1) }
    }
    return 0
}

@When[os == "WASI"]
public func SDL_SetClipboardText_cj(text: CString): Bool {
    return unsafe { three_web_clipboard_cmd(1, text, CPointer<Int8>(), 0) } != 0
}

@When[os == "WASI"]
public func SDL_GetClipboardText_cj(): CString {
    let buf = _clipBuffer()
    let n = unsafe { three_web_clipboard_cmd(2, _empty(), buf, 4096) }
    if (n <= 0) {
        return _empty()
    }
    let bytes = unsafe { Array<UInt8>(Int64(n), { i => (CPointer<UInt8>(buf) + i).read() }) }
    var text = ""
    try {
        text = String.fromUtf8(bytes)
    } catch (e: Exception) {
        return _empty()
    }
    let cs = unsafe { LibC.mallocCString(text) }
    if (let Some(old) <- _clipCs) {
        unsafe { LibC.free(old) }
    }
    _clipCs = Some(cs)
    return cs
}

@When[os == "WASI"]
public func SDL_HasClipboardText_cj(): Bool {
    return unsafe { three_web_clipboard_cmd(3, _empty(), CPointer<Int8>(), 0) } != 0
}

@When[os == "WASI"]
public func SDL_ShowSimpleMessageBox_cj(flags: UInt32, title: CString, message: CString,
                                        window: SDL_Window): Bool {
    return unsafe { three_web_message_box(title, message) } != 0
}

/** @brief[zh-cn] 可执行文件目录（wasm 下为宿主根路径） */
@When[os == "WASI"]
public func SDL_GetBasePath_cj(): CString {
    return unsafe { LibC.mallocCString("/") }
}

/** @brief[zh-cn] 偏好目录（wasm 下由宿主预置） */
@When[os == "WASI"]
public func SDL_GetPrefPath_cj(org: CString, app: CString): CString {
    return unsafe { LibC.mallocCString("/pref/") }
}

/** @brief[zh-cn] 用户目录（wasm 下由宿主预置） */
@When[os == "WASI"]
public func SDL_GetUserFolder_cj(folder: UInt32): CString {
    return unsafe { LibC.mallocCString("/") }
}

/**
 * @brief[zh-cn] 创建目录
 * @attention[wasm] 恒返回 false：wasm 侧无文件系统写权限，需由宿主预置
 */
@When[os == "WASI"]
public func SDL_CreateDirectory_cj(path: CString): Bool {
    return false
}

/** @attention[wasm] 同上：删除路径恒返回 false */
@When[os == "WASI"]
public func SDL_RemovePath_cj(path: CString): Bool {
    return false
}

/** @attention[wasm] 同上：重命名恒返回 false */
@When[os == "WASI"]
public func SDL_RenamePath_cj(oldpath: CString, newpath: CString): Bool {
    return false
}

/** @attention[wasm] 同上：复制文件恒返回 false */
@When[os == "WASI"]
public func SDL_CopyFile_cj(oldpath: CString, newpath: CString): Bool {
    return false
}

/** @brief[zh-cn] 用浏览器打开链接 */
@When[os == "WASI"]
public func SDL_OpenURL_cj(url: CString): Bool {
    return unsafe { three_web_open_url(url) } != 0
}

/** @brief[zh-cn] 当月天数（公历） */
@When[os == "WASI"]
public func SDL_GetDaysInMonth_cj(year: Int32, month: Int32): Int32 {
    if (month < 1 || month > 12) {
        return -1
    }
    if (month == 2) {
        let leap = (year % 4 == 0 && year % 100 != 0) || (year % 400 == 0)
        return if (leap) { 29 } else { 28 }
    }
    if (month == 4 || month == 6 || month == 9 || month == 11) {
        return 30
    }
    return 31
}

/** @brief[zh-cn] 当年第几天（1 起） */
@When[os == "WASI"]
public func SDL_GetDayOfYear_cj(year: Int32, month: Int32, day: Int32): Int32 {
    if (month < 1 || month > 12 || day < 1) {
        return -1
    }
    var total = 0
    for (m in 1..month) {
        total += Int64(SDL_GetDaysInMonth_cj(year, m))
    }
    return Int32(total) + day
}

/** @brief[zh-cn] 星期几（0=周日，与 SDL 一致） */
@When[os == "WASI"]
public func SDL_GetDayOfWeek_cj(year: Int32, month: Int32, day: Int32): Int32 {
    if (month < 1 || month > 12 || day < 1) {
        return -1
    }
    // 蔡勒公式（Gregorian）
    var y = year
    var m = month
    if (m < 3) {
        m += 12
        y -= 1
    }
    let k = y % 100
    let j = y / 100
    var h = (day + (13 * (m + 1)) / 5 + k + k / 4 + j / 4 + 5 * j) % 7
    if (h < 0) {
        h += 7
    }
    // 蔡勒公式 0=周六，转成 0=周日
    return (h + 6) % 7
}

// =============================================================================
// 线程 / 同步原语（wasm32-wasi：基于 Cangjie std.sync + 宿主 wasi-threads 线程池）
// =============================================================================

@When[os == "WASI"]
private func _nextRegId(): Int64 {
    _regMtx.lock()
    _regSeq += 1
    let id = _regSeq
    _regMtx.unlock()
    return id
}

@When[os == "WASI"]
private func _wasiThreadEntry(st: _WasmThread): Int32 {
    st.tid = Thread.currentThread.id
    return unsafe { st.fn(st.data) }
}

@When[os == "WASI"]
private func _startThread(fn: SDL_ThreadFunction, data: CPointer<Unit>): SDL_Thread {
    let st = _WasmThread(fn, data)
    let id = _nextRegId()
    st.future = Some(spawn { => _wasiThreadEntry(st) })
    _regMtx.lock()
    _threadMap.add(id, st)
    _regMtx.unlock()
    return _newHandle(id)
}

@When[os == "WASI"]
public func SDL_CreateThread_cj(fn: SDL_ThreadFunction, name: CString,
                                data: CPointer<Unit>): SDL_Thread {
    return _startThread(fn, data)
}

@When[os == "WASI"]
public func SDL_CreateThreadWithProperties_cj(props: UInt32): SDL_Thread {
    _regMtx.lock()
    let p = _propMap.get(props)
    _regMtx.unlock()
    if (let Some(pr) <- p) {
        if (let Some(entryPtr) <- pr.entry) {
            let fn = unsafe { CFunc<(CPointer<Unit>) -> Int32>(entryPtr) }
            var data: CPointer<Unit> = unsafe { CPointer<Unit>() }
            if (let Some(u) <- pr.userdata) {
                data = u
            }
            return _startThread(fn, data)
        }
    }
    _fail("wasm: thread properties missing entry_function")
    return _newHandle(1)
}

@When[os == "WASI"]
public func SDL_GetCurrentThreadID_cj(): UInt64 {
    return UInt64(Thread.currentThread.id)
}

@When[os == "WASI"]
public func SDL_GetThreadID_cj(thread: SDL_Thread): UInt64 {
    if (thread.isNull()) {
        return 0
    }
    let id = _handleValue(thread)
    _regMtx.lock()
    let st = _threadMap.get(id)
    _regMtx.unlock()
    if (let Some(s) <- st) {
        return UInt64(s.tid)
    }
    return 0
}

@When[os == "WASI"]
public func SDL_WaitThread_cj(thread: SDL_Thread, status: CPointer<Int32>): Unit {
    if (thread.isNull()) {
        return
    }
    let id = _handleValue(thread)
    _regMtx.lock()
    let st = _threadMap.remove(id)
    _regMtx.unlock()
    var rc: Int32 = 0
    if (let Some(s) <- st) {
        if (let Some(f) <- s.future) {
            rc = f.get()
        }
    }
    if (!status.isNull()) {
        unsafe { status.write(rc) }
    }
    unsafe { LibC.free(CPointer<Int64>(thread)) }
}

@When[os == "WASI"]
public func SDL_DetachThread_cj(thread: SDL_Thread): Unit {
    if (thread.isNull()) {
        return
    }
    let id = _handleValue(thread)
    _regMtx.lock()
    _threadMap.remove(id)
    _regMtx.unlock()
    unsafe { LibC.free(CPointer<Int64>(thread)) }
}

@When[os == "WASI"]
public func SDL_CreateMutex_cj(): SDL_Mutex {
    let id = _nextRegId()
    _regMtx.lock()
    _mutexMap.add(id, Mutex())
    _regMtx.unlock()
    return _newHandle(id)
}

@When[os == "WASI"]
private func _getMutex(mutex: SDL_Mutex): Option<Mutex> {
    if (mutex.isNull()) {
        return None
    }
    let id = _handleValue(mutex)
    _regMtx.lock()
    let m = _mutexMap.get(id)
    _regMtx.unlock()
    return m
}

@When[os == "WASI"]
public func SDL_LockMutex_cj(mutex: SDL_Mutex): Unit {
    if (let Some(m) <- _getMutex(mutex)) {
        m.lock()
    }
}

@When[os == "WASI"]
public func SDL_TryLockMutex_cj(mutex: SDL_Mutex): Bool {
    if (let Some(m) <- _getMutex(mutex)) {
        return m.tryLock()
    }
    return false
}

@When[os == "WASI"]
public func SDL_UnlockMutex_cj(mutex: SDL_Mutex): Unit {
    if (let Some(m) <- _getMutex(mutex)) {
        m.unlock()
    }
}

@When[os == "WASI"]
public func SDL_DestroyMutex_cj(mutex: SDL_Mutex): Unit {
    if (mutex.isNull()) {
        return
    }
    let id = _handleValue(mutex)
    _regMtx.lock()
    _mutexMap.remove(id)
    _regMtx.unlock()
    unsafe { LibC.free(CPointer<Int64>(mutex)) }
}

@When[os == "WASI"]
public func SDL_CreateRWLock_cj(): SDL_RWLock {
    let id = _nextRegId()
    _regMtx.lock()
    _rwMap.add(id, ReadWriteLock())
    _regMtx.unlock()
    return _newHandle(id)
}

@When[os == "WASI"]
private func _getRW(rw: SDL_RWLock): Option<ReadWriteLock> {
    if (rw.isNull()) {
        return None
    }
    let id = _handleValue(rw)
    _regMtx.lock()
    let r = _rwMap.get(id)
    _regMtx.unlock()
    return r
}

@When[os == "WASI"]
public func SDL_LockRWLockForReading_cj(rwlock: SDL_RWLock): Unit {
    if (let Some(r) <- _getRW(rwlock)) {
        r.readLock.lock()
    }
}

@When[os == "WASI"]
public func SDL_LockRWLockForWriting_cj(rwlock: SDL_RWLock): Unit {
    if (let Some(r) <- _getRW(rwlock)) {
        r.writeLock.lock()
    }
}

@When[os == "WASI"]
public func SDL_TryLockRWLockForReading_cj(rwlock: SDL_RWLock): Bool {
    if (let Some(r) <- _getRW(rwlock)) {
        return r.readLock.tryLock()
    }
    return false
}

@When[os == "WASI"]
public func SDL_TryLockRWLockForWriting_cj(rwlock: SDL_RWLock): Bool {
    if (let Some(r) <- _getRW(rwlock)) {
        return r.writeLock.tryLock()
    }
    return false
}

@When[os == "WASI"]
public func SDL_UnlockRWLock_cj(rwlock: SDL_RWLock): Unit {
    if (let Some(r) <- _getRW(rwlock)) {
        r.writeLock.unlock()
    }
}

@When[os == "WASI"]
public func SDL_DestroyRWLock_cj(rwlock: SDL_RWLock): Unit {
    if (rwlock.isNull()) {
        return
    }
    let id = _handleValue(rwlock)
    _regMtx.lock()
    _rwMap.remove(id)
    _regMtx.unlock()
    unsafe { LibC.free(CPointer<Int64>(rwlock)) }
}

@When[os == "WASI"]
public func SDL_CreateSemaphore_cj(initial_value: UInt32): SDL_Semaphore {
    let id = _nextRegId()
    _regMtx.lock()
    _semMap.add(id, _WasmSem(Int64(initial_value)))
    _regMtx.unlock()
    return _newHandle(id)
}

@When[os == "WASI"]
private func _getSem(sem: SDL_Semaphore): Option<_WasmSem> {
    if (sem.isNull()) {
        return None
    }
    let id = _handleValue(sem)
    _regMtx.lock()
    let s = _semMap.get(id)
    _regMtx.unlock()
    return s
}

@When[os == "WASI"]
public func SDL_DestroySemaphore_cj(sem: SDL_Semaphore): Unit {
    if (sem.isNull()) {
        return
    }
    let id = _handleValue(sem)
    _regMtx.lock()
    _semMap.remove(id)
    _regMtx.unlock()
    unsafe { LibC.free(CPointer<Int64>(sem)) }
}

@When[os == "WASI"]
public func SDL_WaitSemaphore_cj(sem: SDL_Semaphore): Unit {
    if (let Some(s) <- _getSem(sem)) {
        s.mtx.lock()
        while (s.count <= 0) {
            s.get().wait()
        }
        s.count -= 1
        s.mtx.unlock()
    }
}

@When[os == "WASI"]
public func SDL_TryWaitSemaphore_cj(sem: SDL_Semaphore): Bool {
    if (let Some(s) <- _getSem(sem)) {
        s.mtx.lock()
        var ok = false
        if (s.count > 0) {
            s.count -= 1
            ok = true
        }
        s.mtx.unlock()
        return ok
    }
    return false
}

@When[os == "WASI"]
public func SDL_WaitSemaphoreTimeout_cj(sem: SDL_Semaphore, timeoutMS: Int32): Bool {
    if (let Some(s) <- _getSem(sem)) {
        s.mtx.lock()
        if (s.count <= 0 && timeoutMS > 0) {
            s.get().wait(timeout: Duration.millisecond * Int64(timeoutMS))
        }
        var ok = false
        if (s.count > 0) {
            s.count -= 1
            ok = true
        }
        s.mtx.unlock()
        return ok
    }
    return false
}

@When[os == "WASI"]
public func SDL_SignalSemaphore_cj(sem: SDL_Semaphore): Unit {
    if (let Some(s) <- _getSem(sem)) {
        s.mtx.lock()
        s.count += 1
        s.get().notify()
        s.mtx.unlock()
    }
}

@When[os == "WASI"]
public func SDL_CreateCondition_cj(): SDL_Condition {
    let id = _nextRegId()
    _regMtx.lock()
    _condMap.add(id, _WasmCond())
    _regMtx.unlock()
    return _newHandle(id)
}

@When[os == "WASI"]
private func _getCond(cond: SDL_Condition): Option<_WasmCond> {
    if (cond.isNull()) {
        return None
    }
    let id = _handleValue(cond)
    _regMtx.lock()
    let c = _condMap.get(id)
    _regMtx.unlock()
    return c
}

@When[os == "WASI"]
public func SDL_DestroyCondition_cj(cond: SDL_Condition): Unit {
    if (cond.isNull()) {
        return
    }
    let id = _handleValue(cond)
    _regMtx.lock()
    _condMap.remove(id)
    _regMtx.unlock()
    unsafe { LibC.free(CPointer<Int64>(cond)) }
}

@When[os == "WASI"]
public func SDL_SignalCondition_cj(cond: SDL_Condition): Unit {
    if (let Some(c) <- _getCond(cond)) {
        c.mtx.lock()
        c.get().notify()
        c.mtx.unlock()
    }
}

@When[os == "WASI"]
public func SDL_BroadcastCondition_cj(cond: SDL_Condition): Unit {
    if (let Some(c) <- _getCond(cond)) {
        c.mtx.lock()
        c.get().notifyAll()
        c.mtx.unlock()
    }
}

@When[os == "WASI"]
public func SDL_WaitCondition_cj(cond: SDL_Condition, mutex: SDL_Mutex): Bool {
    if (let Some(c) <- _getCond(cond)) {
        if (let Some(m) <- _getMutex(mutex)) {
            c.mtx.lock()
            let cc = c.get()
            m.unlock()
            cc.wait()
            m.lock()
            c.mtx.unlock()
            return true
        }
    }
    return true
}

@When[os == "WASI"]
public func SDL_WaitConditionTimeout_cj(cond: SDL_Condition, mutex: SDL_Mutex,
                                        timeoutMS: Int32): Bool {
    if (let Some(c) <- _getCond(cond)) {
        if (let Some(m) <- _getMutex(mutex)) {
            c.mtx.lock()
            let cc = c.get()
            m.unlock()
            let ms: Int64 = if (timeoutMS > 0) { Int64(timeoutMS) } else { 0 }
            let ok = cc.wait(timeout: Duration.millisecond * ms)
            m.lock()
            c.mtx.unlock()
            return ok
        }
    }
    return false
}

@When[os == "WASI"]
public func SDL_SetCurrentThreadPriority_cj(priority: Int32): Bool {
    return false
}

// =============================================================================
// 内部：当前活动窗口（光标/可见性命令没有窗口参数时使用最近创建的窗口）
// =============================================================================


/**
 * @brief[zh-cn] 当前活动窗口（光标/可见性命令没有窗口参数时使用最近创建的窗口）
 */
@When[os == "WASI"]
private func _activeWindow(): SDL_Window {
    return _activeWin
}
