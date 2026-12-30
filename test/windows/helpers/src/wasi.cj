package test_helpers

/**
 * WASI/WebGL2 浏览器入口（three_app_* 宿主协议）。
 *
 * 桌面端由 WindowEngine 的窗口泵线程驱动 onInit/onFrame/onClose；WASI 下浏览器
 * 持有帧时钟（requestAnimationFrame），因此导出：
 *   three_app_boot(w,h) -> 1 启动 TestWindow（同步完成初始化）
 *   three_app_frame(dt) -> 1 继续 / 0 结束（窗口关闭或跑满帧预算）
 *   three_app_resize / three_app_shutdown
 * 每帧把驱动权交给 WindowEngine.stepFrame，桌面端代码与行为完全不变。
 */

import std.core.*
import three.window.*

@When[os == "WASI"]
foreign func fflush(stream: CPointer<UInt8>): Int32

/// WASI 下 stdout 全缓冲：在关键返回点 flush，保证宿主控制台实时可见日志。
@When[os == "WASI"]
func flushLog(): Unit {
    unsafe { fflush(CPointer<UInt8>()) }
}

@When[os == "WASI"]
private var gWin: Option<TestWindow> = None

@When[os == "WASI"]
private var gFrames: Int64 = 0

/// 帧预算（0 = 不自动关闭，由用户关闭；>0 跑满后 requestClose，便于无人值守回归）
@When[os == "WASI"]
private var gMaxFrames: Int64 = 0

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
        // 步骤 1：计算类断言（无需窗口）失败则直接退出
        if (!runHelperChecks()) {
            eprintln("[wasm-helpers] helper checks failed")
            flushLog()
            return 0
        }
        let win = TestWindow()
        if (!win.start(title: "three4cj (wasm)", width: w, height: h)) {
            eprintln("[wasm-helpers] WindowEngine.start failed")
            flushLog()
            return 0
        }
        win.setResizable(false)
        gWin = Some(win)
        gFrames = 0
        println("[wasm-helpers] booted ${win.getWidth()}x${win.getHeight()}")
        flushLog()
        return 1
    } catch (e: Exception) {
        eprintln("[wasm-helpers] boot exception: ${e}")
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
            if (gMaxFrames > 0 && gFrames >= gMaxFrames) {
                println("[wasm-helpers] frame budget ${gMaxFrames} reached, closing")
                win.requestClose()
            }
            if (!win.stepFrame(deltaMs)) {
                println("[wasm-helpers] closed after ${gFrames} frames")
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
    println("=== three4cj (wasm32-wasi) ===")
    return 0
}
