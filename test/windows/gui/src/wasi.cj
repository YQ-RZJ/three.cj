package test_gui

/**
 * WASI/WebGL2 浏览器入口（three_app_* 宿主协议）。
 *
 * 桌面端按顺序 win.show() + win.wait() 阻塞等待三个声明式窗口测试；
 * 浏览器下主线程不能阻塞，改为状态机：
 *   测试 1（无 ui，30 帧自关）→ 测试 2（ui 体）→ 测试 3（自绘控件）
 * 测试 2/3 原本需人工关闭，WASI 下给每窗一个帧预算（gMaxFrames）自动 close。
 */

import std.core.*
import three.window.Window

@When[os == "WASI"]
foreign func fflush(stream: CPointer<UInt8>): Int32

/// WASI 下 stdout 全缓冲：在关键返回点 flush，保证宿主控制台实时可见测试日志。
@When[os == "WASI"]
func flushLog(): Unit {
    unsafe { fflush(CPointer<UInt8>()) }
}

@When[os == "WASI"]
private var gWin: Option<Window> = None

@When[os == "WASI"]
private var gTestIdx: Int64 = 0

@When[os == "WASI"]
private var gFrames: Int64 = 0

@When[os == "WASI"]
private var gMaxFrames: Int64 = 600

@When[os == "WASI"]
private var gAllDone: Bool = false

@When[os == "WASI"]
func startTest(idx: Int64): Option<Window> {
    match (idx) {
        case 0 => return NoUiWindowTest().start()
        case 1 => return UiWindowTest().start()
        case 2 => return CustomWidgetsTest().start()
        case _ => return None
    }
}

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
    try {
        gTestIdx = 0
        gFrames = 0
        gAllDone = false
        println("[wasm-gui] test 1: NoUiWindowTest")
        match (startTest(0)) {
            case Some(win) =>
                gWin = Some(win)
                flushLog()
                return 1
            case None =>
                eprintln("[wasm-gui] test 1 window failed")
                flushLog()
                return 0
        }
    } catch (e: Exception) {
        eprintln("[wasm-gui] boot exception: ${e}")
        flushLog()
        return 0
    }
}

@When[os == "WASI"]
@C
public func three_app_frame(deltaMs: Float64): Int32 {
    if (gAllDone) {
        return 0
    }
    match (gWin) {
        case Some(win) =>
            gFrames += 1
            if (gFrames >= gMaxFrames) {
                println("[wasm-gui] test ${gTestIdx + 1} frame budget ${gMaxFrames} reached, closing")
                win.close()
            }
            if (!win.getEngine().stepFrame(deltaMs)) {
                println("[wasm-gui] test ${gTestIdx + 1} closed after ${gFrames} frames")
                gWin = None
                gTestIdx += 1
                if (gTestIdx >= 3) {
                    gAllDone = true
                    println("[wasm-gui] all 3 tests finished")
                    flushLog()
                    return 0
                }
                println("[wasm-gui] test ${gTestIdx + 1} starting")
                match (startTest(gTestIdx)) {
                    case Some(next) =>
                        gWin = Some(next)
                        gFrames = 0
                        flushLog()
                        return 1
                    case None =>
                        eprintln("[wasm-gui] test ${gTestIdx + 1} window failed")
                        gAllDone = true
                        flushLog()
                        return 0
                }
            }
            flushLog()
            return 1
        case None =>
            gAllDone = true
            flushLog()
            return 0
    }
}

@When[os == "WASI"]
@C
public func three_app_resize(width: Int32, height: Int32): Int32 {
    let w = if (width > 0) { width } else { 1i32 }
    let h = if (height > 0) { height } else { 1i32 }
    match (gWin) {
        case Some(win) =>
            win.getEngine().setSize(w, h)
            return 1
        case None => return 0
    }
}

@When[os == "WASI"]
@C
public func three_app_shutdown(): Int32 {
    match (gWin) {
        case Some(win) =>
            win.close()
            win.getEngine().stepFrame(0.0)
            gWin = None
        case None => ()
    }
    gAllDone = true
    flushLog()
    return 1
}

@When[os == "WASI"]
main(): Int64 {
    println("=== test_gui: declarative Window integration (wasm32-wasi) ===")
    return 0
}
