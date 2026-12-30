package sp_texture_compressed

/**
 * sp_texture_compressed 入口：压缩纹理（DDS BC1 + mip 链）视觉测试。
 *
 * 运行：在本目录执行 cjpm run
 * 抓帧时可延长运行时间，便于 renderdoc 注入：
 *   COMPRESSED_TEX_FRAMES=600   运行帧数（默认 300，跑完自动关闭）
 *   COMPRESSED_TEX_SLEEP_MS=16  帧间休眠毫秒（默认 16）
 *
 * 判定：DDS 解析出的 mip 链（层数/逐层字节数/格式）全部符合预期 → PASS
 *       （渲染画面证据由 RenderDoc 抓帧导出渲染目标核验）
 */

import std.env.getVariable
import std.convert.*
import std.time.*
import three.renderers.ThreeRenderer
import three.renderers.common.*
import three.window.*
import three.core.math.*
import three.scene.scenegraph.*
import three.renderers.cameras.*
import three.renderers.textures.*
import three.core.thread.sleep

public class TestWindow <: WindowEngine {
    var renderer: ThreeRenderer = ThreeRenderer()
    var objs: SceneObjects = SceneObjects(
        scene: Scene(),
        camera: PerspectiveCamera(fov: 50.0, aspect: 1.0, near: 0.1, far: 100.0),
        valid: false)
    var frame: Int64 = 0
    var totalFrames: Int64 = 0
    var startTime: MonoTime = MonoTime.now()
    let maxFrames: Int64
    let frameSleepMs: Int64
    var finished: Bool = false

    public init(maxFrames!: Int64 = 300, frameSleepMs!: Int64 = 16) {
        this.maxFrames = maxFrames
        this.frameSleepMs = frameSleepMs
    }

    public override func onInit(): Unit {
        let hwnd = this.getNativeWindowHandle()
        let w = this.getWidth()
        let h = this.getHeight()
        println("[1/3] 初始化 BgfxRenderer（窗口 ${hwnd}, ${w}x${h}）...")
        this.renderer.setPixelRatio(Float64(this.getPixelRatio()))
        if (!this.renderer.initialize(hwnd, w, h, options: RendererInitOptions( vsync: true ))) {
            println("  ThreeRenderer.initialize 失败!")
            this.requestClose()
            return
        }
        this.renderer.setSize(w, h)
        this.renderer.setClearColor(Color(0x18, 0x18, 0x20))
        this.renderer.setDebugText(true)

        println("[2/3] 创建场景（DDS BC1 + mip 链 3 块面板）...")
        this.objs = createScene(w, h)
    }

    public override func onFrame(dt: Float64): Unit {
        this.totalFrames++
        this.frame++

        let w = this.getWidth()
        let h = this.getHeight()
        this.objs.camera.aspect = Float64(w) / Float64(if (h > 1) { h } else { 1i32 })
        this.objs.camera.updateProjectionMatrix()

        this.renderer.dbgTextClear(0x00, small: false)
        let parseText = if (this.objs.valid) { "parse PASS" } else { "parse FAIL" }
        this.renderer.dbgTextPrintf(0, 0, 0x0f, "DDS BC1 512x512 mips=10 | A uv4(ref) B repeat4 C repeat2+offset D repeat0.5+rot30")
        this.renderer.dbgTextPrintf(0, 1, 0x0e, "compressed tex upload: " + parseText)

        this.renderer.render(this.objs.scene, this.objs.camera)

        if (this.frame % 60 == 1) {
            let elapsed = Float64((MonoTime.now() - this.startTime).toMilliseconds()) / 1000.0
            println("  [render] frame=${this.frame} time=${elapsed.toString()}s")
        }
        if (this.frame >= this.maxFrames && !this.finished) {
            this.finished = true
            this.requestClose()
            return
        }
        // 帧间留出时间，便于外部抓帧工具（renderdoc）连接并抓取本测试帧
        sleep(UInt32(this.frameSleepMs))
    }

    public override func onClose(): Unit {
        println("[3/3] 清理资源...")
        this.renderer.release()
        println("  总帧数: ${this.totalFrames}")
        println(if (this.objs.valid) {
            "PASS: DDS(BC1) mip 链解析/上传前置断言全部通过"
        } else {
            "FAIL: DDS(BC1) mip 链断言失败"
        })
    }
}

@When[os != "WASI"]
main(): Int64 {
    println("=== sp_texture_compressed：DDS(BC1) 压缩纹理 + mip 链视觉测试 ===")
    println("")
    let frames = match (getVariable("COMPRESSED_TEX_FRAMES")) {
        case Some(v) => Int64.tryParse(v) ?? 300
        case None => 300
    }
    let sleepMs = match (getVariable("COMPRESSED_TEX_SLEEP_MS")) {
        case Some(v) => Int64.tryParse(v) ?? 16
        case None => 16
    }
    let win = TestWindow(maxFrames: frames, frameSleepMs: sleepMs)
    if (!win.start(title: "compressed texture mip test", width: 1280, height: 720)) {
        println("FAIL: WindowEngine.start 失败!")
        return 1
    }
    win.wait()
    return if (win.objs.valid) { 0 } else { 1 }
}
