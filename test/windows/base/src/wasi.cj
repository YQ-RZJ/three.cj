package threeTest

/**
 * WASI/WebGL2 browser entry for the base colored-cube demo.
 *
 * The desktop entry owns a WindowEngine and blocks in wait(). Under WASI the
 * browser owns the frame clock, so the renderer is created once and driven by
 * the exported three_base_frame() function from requestAnimationFrame.
 */

import std.core.*
import three.core.math.*
import three.renderers.ThreeRenderer
import three.renderers.common.*
import three.renderers.cameras.*
import three.scene.scenegraph.*
import three.scene.entity.*
import three.profiler.*

@When[os == "WASI"]
foreign func fflush(stream: CPointer<UInt8>): Int32

/// WASI 下 stdout 全缓冲：每帧末 flush 一次，保证宿主控制台实时可见日志。
@When[os == "WASI"]
func flushLog(): Unit {
    unsafe { fflush(CPointer<UInt8>()) }
}

@When[os == "WASI"]
private var gRenderer: Option<ThreeRenderer> = None

@When[os == "WASI"]
private var gScene: Option<Scene> = None

@When[os == "WASI"]
private var gCamera: Option<PerspectiveCamera> = None

@When[os == "WASI"]
private var gMesh: Option<Mesh> = None

@When[os == "WASI"]
private var gElapsed: Float64 = 0.0

@When[os == "WASI"]
private var gFrames: Int64 = 0

@When[os == "WASI"]
private var gBooted: Bool = false

/**
 * Allocator exports consumed by the Emscripten WebGL import module.
 * webgl.js rebinds the GL module's memory views to the Cangjie linear memory;
 * these two functions let its temporary allocations use the same heap.
 */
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

/**
 * Create the renderer and the same scene as the desktop demo.
 * Returns 1 on success and 0 on failure; the JS host reports the failure.
 */
@When[os == "WASI"]
@C
public func three_base_boot(width: Int32, height: Int32): Int32 {
    if (gBooted) {
        return 1
    }

    let w = if (width > 0) { width } else { 1280i32 }
    let h = if (height > 0) { height } else { 720i32 }
    try {
        let renderer = ThreeRenderer()
        println("[wasm-base] renderer created")
        // bgfx treats a null swapChain.nwh as headless mode, which rejects a
        // non-zero backbuffer size; WASI WebGL ignores nwh, so pass a non-null
        // sentinel to keep the browser path on the normal renderer path.
        let ok = renderer.initialize(UIntNative(1), w, h, options: RendererInitOptions(vsync: true))
        println("[wasm-base] initialize ok=${ok}")
        if (!ok) {
            println("[wasm-base] ThreeRenderer.initialize failed")
            flushLog()
            return 0
        }
        let rendererType = renderer.getRendererType()
        if (rendererType.value() != GfxRendererType.OpenGLES.value()) {
            println("[wasm-base] expected OpenGLES/WebGL2, got rendererType=${rendererType.value()}")
            renderer.release()
            flushLog()
            return 0
        }

        renderer.setSize(w, h)
        renderer.setClearColor(Color(0x30, 0x30, 0x60))
        let (scene, camera, mesh) = createScene(w, h)

        gRenderer = Some(renderer)
        gScene = Some(scene)
        gCamera = Some(camera)
        gMesh = Some(mesh)
        gElapsed = 0.0
        gFrames = 0
        gBooted = true
        println("[wasm-base] booted ${w}x${h}; start requestAnimationFrame")
        flushLog()
        return 1
    } catch (e: Exception) {
        eprintln("[wasm-base] boot exception: ${e}")
        flushLog()
        return 0
    }
}

/**
 * Advance the cube and render one frame.
 * deltaMs is supplied by requestAnimationFrame; invalid values fall back to 16 ms.
 */
@When[os == "WASI"]
@C
public func three_base_frame(deltaMs: Float64): Int32 {
    if (!gBooted) {
        return 0
    }

    let dt = if (deltaMs > 0.0 && deltaMs < 1000.0) { deltaMs } else { 16.0 }
    gElapsed += dt / 1000.0
    gFrames += 1

    let angle = gElapsed * 4.0
    if (let Some(mesh) <- gMesh) {
        mesh.rotation.x = angle * 0.5
        mesh.rotation.y = angle * 0.7
    }

    if (let Some(renderer) <- gRenderer) {
        if (let Some(scene) <- gScene) {
            if (let Some(camera) <- gCamera) {
                renderer.render(scene, camera)
            }
        }
    }
    if (gFrames == 2) {
        ProfilerState.start()
    }
    if (gFrames >= 2) {
        ProfFrame.mark("base.frame")
    }

    if (gFrames % 60 == 1) {
        println("[wasm-base] frame=${gFrames} time=${gElapsed}s")
    }
    flushLog()
    return 1
}

@When[os == "WASI"]
@C
public func three_base_resize(width: Int32, height: Int32): Int32 {
    let w = if (width > 0) { width } else { 1i32 }
    let h = if (height > 0) { height } else { 1i32 }
    if (let Some(renderer) <- gRenderer) {
        renderer.setSize(w, h)
    }
    if (let Some(camera) <- gCamera) {
        camera.aspect = Float64(w) / Float64(h)
        camera.updateProjectionMatrix()
    }
    return 1
}

@When[os == "WASI"]
@C
public func three_base_shutdown(): Int32 {
    if (let Some(renderer) <- gRenderer) {
        renderer.release()
    }
    // ProfilerState.stop()
    gRenderer = None
    gScene = None
    gCamera = None
    gMesh = None
    gBooted = false
    return 1
}

/**
 * Command entry kept for the _start fallback path. The browser host normally
 * calls three_host_call_ctors, then the exported cj_entry$ once (which runs
 * Cangjie package initialization and this banner), then drives the exported
 * frame functions.
 */
@When[os == "WASI"]
main(): Int64 {
    println("=== three4cj base WebGL2 (wasm32-wasi) ===")
    return 0
}
