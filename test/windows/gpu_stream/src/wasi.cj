package gpuStreamTest

/**
 * WASI/WebGL2 浏览器入口（three_app_* 宿主协议）。
 * 与桌面端的唯一差别：帧时钟由浏览器持有，每帧经 WindowEngine.stepFrame 驱动。
 * 说明：WebGL2 没有 compute shader / SSBO，本测试在浏览器里会如实报告
 * "compute supported: false"，属于平台能力限制而非缺陷。
 */

import std.core.*

@When[os == "WASI"]
foreign func fflush(stream: CPointer<UInt8>): Int32

/// WASI 下 stdout 全缓冲：每帧末 flush 一次，保证宿主控制台实时可见测试日志。
@When[os == "WASI"]
func flushLog(): Unit {
    unsafe { fflush(CPointer<UInt8>()) }
}

@When[os == "WASI"]
private var gWin: Option<TestWindow> = None

@When[os == "WASI"]
private var gFrames: Int64 = 0

/// 浏览器下无人手动关闭：兜底帧预算，避免宿主无限等待。
@When[os == "WASI"]
private var gMaxFrames: Int64 = 120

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
    let w = if (width > 0) { width } else { 640i32 }
    let h = if (height > 0) { height } else { 480i32 }
    try {
        let win = TestWindow()
        if (!win.start(title: "GPU Stream Test (wasm)", width: w, height: h)) {
            eprintln("[wasm-gpu-stream] WindowEngine.start failed")
            flushLog()
            return 0
        }
        gWin = Some(win)
        gFrames = 0
        println("[wasm-gpu-stream] booted ${w}x${h}")
        flushLog()
        return 1
    } catch (e: Exception) {
        eprintln("[wasm-gpu-stream] boot exception: ${e}")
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
                println("[wasm-gpu-stream] frame budget ${gMaxFrames} reached, closing")
                win.requestClose()
            }
            if (!win.stepFrame(deltaMs)) {
                println("[wasm-gpu-stream] closed after ${gFrames} frames")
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
    println("=== GPU Vertex Stream (Instanced Draw) Test (wasm32-wasi) ===")
    return 0
}
