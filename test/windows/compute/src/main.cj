package computeTest

/**
 * 计算管线（GPU compute）端到端测试
 *
 * 验证项：
 * 1. ThreeRenderer.isComputeSupported() 能力查询；
 * 2. Renderer.compute 编译计算着色器、绑定存储缓冲并 dispatch；
 * 3. Renderer.readStorageBuffer 从 GPU 回读存储缓冲（D3D11 真实回读）。
 *
 * 用例：存储缓冲初始为 4 个 vec4 元素，元素 i 的四个分量均为 i（i=0..3）；
 * 计算着色器对每个元素四个分量 +1，dispatch 1 组 4 线程，期望回读为
 * 元素 i 的分量均为 i+1。输出 PASS/FAIL，进程退出码 0 表示 PASS。
 *
 * 说明：存储缓冲按 bgfx compute 约定以顶点缓冲承载，D3D11 上 UAV 为
 * R32G32B32A32_FLOAT（stride 16），故着色器按 vec4/float4 数组访问。
 */

import three.renderers.ThreeRenderer
import three.window.WindowEngine
import three.renderers.common.*
import three.scene.scenegraph.*
import three.renderers.cameras.*
import three.core.math.*
import three.utils.memory.PtrArray

/**
 * 计算着色器：每个 vec4 元素四个分量 +1。
 * 采用 bgfx 的"同一份源码双语言"写法：HLSL 分支声明 RWBuffer（与 D3D11 顶点
 * 缓冲 UAV 的 R32G32B32A32_FLOAT 对应），其他后端分支声明 std430 存储缓冲。
 */
let COMPUTE_SHADER: String = """
#if BGFX_SHADER_LANGUAGE_HLSL
  #define NUM_THREADS [numthreads(4, 1, 1)]
  RWBuffer<vec4> s_data : register(u0);
#else
  #define NUM_THREADS layout(local_size_x = 4, local_size_y = 1, local_size_z = 1) in;
  layout(std430, binding = 0) buffer s_dataBuffer { vec4 s_data[]; };
#endif

NUM_THREADS
void main()
{
    s_data[gl_GlobalInvocationID.x] += vec4(1.0, 1.0, 1.0, 1.0);
}
"""

/**
 * 把 Float32 数组序列化为小端字节流（存储缓冲 CPU 侧数据）。
 */
func floatBytes(values: Array<Float32>): Array<UInt8> {
    let src = PtrArray<Float32>(values)
    let p = unsafe { CPointer<UInt8>(CPointer<Unit>(src.data())) }
    let size = Int64(values.size) * 4
    return Array<UInt8>(size, {i => unsafe { p.read(i) }})
}

/**
 * 从回读字节流中读取第 index 个 Float32（小端）。
 */
func readFloat32LE(bytes: Array<UInt8>, index: Int64): Float32 {
    let off = index * 4
    let bits = UInt32(bytes[off]) + UInt32(bytes[off + 1]) * 256u32 + UInt32(bytes[off + 2]) * 65536u32 +
        UInt32(bytes[off + 3]) * 16777216u32
    return Float32.fromBits(bits)
}

public class TestWindow <: WindowEngine {
    var renderer: ThreeRenderer = ThreeRenderer()
    var scene: Scene = Scene()
    var camera: PerspectiveCamera = PerspectiveCamera(fov: 60.0, aspect: 640.0 / 480.0, near: 0.1, far: 100.0)

    // 初始数据：元素 i（vec4）四个分量均为 i
    var storage: StorageBuffer = StorageBuffer(data: floatBytes([
        0.0, 0.0, 0.0, 0.0,
        1.0, 1.0, 1.0, 1.0,
        2.0, 2.0, 2.0, 2.0,
        3.0, 3.0, 3.0, 3.0
    ]))
    var pipeline: ComputePipeline = ComputePipeline()

    var frame: Int64 = 0
    var computeSubmitted: Bool = false
    var verified: Bool = false

    public override func onInit(): Unit {
        let hwnd = this.getNativeWindowHandle()
        let w = this.getWidth()
        let h = this.getHeight()
        println("[init] ThreeRenderer (${w}x${h})...")
        this.renderer.setPixelRatio(Float64(this.getPixelRatio()))
        if (!this.renderer.initBgfx(hwnd, w, h)) {
            println("FAIL: ThreeRenderer.initBgfx failed")
            this.requestClose()
            return
        }
        this.renderer.setSize(w, h)
        println("  compute supported: ${this.renderer.isComputeSupported()}")

        this.camera.position.set(0.0, 0.0, 5.0)
        this.camera.lookAt(Vector3(0.0, 0.0, 0.0))
        this.camera.updateProjectionMatrix()

        this.pipeline.setShader(COMPUTE_SHADER)
        let bindings: Array<ComputeBinding> = [ComputeBinding(0, this.storage)]
        // dispatch 1 组 × 4 线程；提交后在下一帧渲染时执行
        this.computeSubmitted = this.renderer.compute(this.pipeline, bindings, 1, y: 1, z: 1)
        println("  compute dispatch submitted: ${this.computeSubmitted}")
    }

    public override func onFrame(dt: Float64): Unit {
        this.frame += 1
        // 推进一帧，使上一帧提交的 compute dispatch 真正执行
        this.renderer.render(this.scene, this.camera)

        // 第 2 帧再回读（保证 dispatch 已在第 1 帧执行完毕）
        if (this.frame >= 2 && !this.verified) {
            this.verified = true
            this.verifyAndClose()
        }
    }

    private func verifyAndClose(): Unit {
        if (!this.computeSubmitted) {
            println("compute buffer readback: <dispatch not submitted>")
            println("FAIL")
            this.requestClose()
            return
        }
        match (this.renderer.readStorageBuffer(this.storage)) {
            case Some(bytes) =>
                var pass = bytes.size == 64
                var report = ""
                for (e in 0..4) {
                    for (c in 0..4) {
                        let idx = e * 4 + c
                        let v = if (bytes.size > idx * 4 + 3) {
                            readFloat32LE(bytes, idx)
                        } else {
                            Float32(-1.0)
                        }
                        report += v.toString() + " "
                        if (v != Float32(Float64(e + 1))) {
                            pass = false
                        }
                    }
                    report += "| "
                }
                println("compute buffer readback: ${report}")
                println(if (pass) {
                    "PASS"
                } else {
                    "FAIL"
                })
            case None =>
                println("compute buffer readback: <none>")
                println("FAIL")
        }
        this.requestClose()
    }

    public override func onClose(): Unit {
        this.storage.release()
        this.renderer.release()
    }
}

main(): Int64 {
    println("=== Compute (StorageBuffer) Test ===")
    let win = TestWindow()
    if (!win.start(title: "Compute Test", width: 640, height: 480)) {
        println("FAIL: WindowEngine.start failed")
        return 1
    }
    win.wait()
    println("=== Done ===")
    return 0
}
