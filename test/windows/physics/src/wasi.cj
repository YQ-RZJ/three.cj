package threePhysicsTest

/**
 * WASI/WebGL2 浏览器入口（three_app_* 宿主协议）。
 * 帧时钟由浏览器持有：每帧经 WindowEngine.stepFrame 驱动 onInit/onFrame/onClose，
 * 物理固定步进、Jolt 后端与渲染路径与桌面端一致。
 * 测试自身在 1200 帧后 requestClose；此处再设一个兜底帧预算。
 */

import std.core.*

@When[os == "WASI"]
foreign func fflush(stream: CPointer<UInt8>): Int32

/// WASI 下 stdout 全缓冲：在关键返回点 flush，保证宿主控制台实时可见测试日志。
@When[os == "WASI"]
func flushLog(): Unit {
    unsafe { fflush(CPointer<UInt8>()) }
}

@When[os == "WASI"]
private var gWin: Option<TestWindow> = None

@When[os == "WASI"]
private var gFrames: Int64 = 0

@When[os == "WASI"]
private var gMaxFrames: Int64 = 1500

@When[os == "WASI"]
@C
public func three_host_malloc(size: UInt32): CPointer<UInt8> {
    return unsafe { LibC.malloc<UInt8>(count: Int64(size)) }
}

@When[os == "WASI"]
@C
public func three_host_free(ptr: CPointer<UInt8>): Unit {
    unsafe { LibC.free(ptr) }
}

@When[os == "WASI"]
@C
public func three_app_boot(width: Int32, height: Int32): Int32 {
    if (let Some(_) <- gWin) {
        return 1
    }
    let w = if (width > 0) { width } else { 1280i32 }
    let h = if (height > 0) { height } else { 720i32 }
    try {
        let win = TestWindow()
        if (!win.start(title: "three4cj Physics + renderers (wasm)", width: w, height: h)) {
            eprintln("[wasm-physics] WindowEngine.start failed")
            flushLog()
            return 0
        }
        win.setResizable(false)
        gWin = Some(win)
        gFrames = 0
        println("[wasm-physics] booted ${win.getWidth()}x${win.getHeight()}")
        flushLog()
        return 1
    } catch (e: Exception) {
        eprintln("[wasm-physics] boot exception: ${e}")
        flushLog()
        return 0
    }
}

@When[os == "WASI"]
@C
public func three_app_frame(deltaMs: Float64): Int32 {
    match (gWin) {
        case Some(win) =>
            gFrames += 1
            if (gFrames >= gMaxFrames) {
                println("[wasm-physics] frame budget ${gMaxFrames} reached, closing")
                win.requestClose()
            }
            if (!win.stepFrame(deltaMs)) {
                println("[wasm-physics] closed after ${gFrames} frames")
                flushLog()
                gWin = None
                return 0
            }
            flushLog()
            return 1
        case None => return 0
    }
}

@When[os == "WASI"]
@C
public func three_app_resize(width: Int32, height: Int32): Int32 {
    let w = if (width > 0) { width } else { 1i32 }
    let h = if (height > 0) { height } else { 1i32 }
    match (gWin) {
        case Some(win) =>
            win.setSize(w, h)
            return 1
        case None => return 0
    }
}

@When[os == "WASI"]
@C
public func three_app_shutdown(): Int32 {
    match (gWin) {
        case Some(win) =>
            win.requestClose()
            win.stepFrame(0.0)
            gWin = None
        case None => ()
    }
    flushLog()
    return 1
}

@When[os == "WASI"]
main(): Int64 {
    println("=== three4cj Physics + renderers (wasm32-wasi) ===")
    return 0
}
