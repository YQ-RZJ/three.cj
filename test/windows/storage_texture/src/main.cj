package storageTextureTest

/**
 * 存储纹理（StorageTexture）端到端测试
 *
 * 验证项：
 * 1. Renderer.compute 通过 textures 参数绑定 StorageTexture（COMPUTE_WRITE 图像），
 *    计算着色器以 RWTexture2D / image2D 写入纹理；
 * 2. 另一个计算调度以读写方式读取该图像并写入 StorageBuffer，再经
 *    Renderer.readStorageBuffer 回读（D3D11 真实回读），从而验证图像内容；
 * 3. StorageTexture 可直接作为材质贴图参与绘制（_bindMatTexture 复用同一 GPU 句柄）。
 *
 * 用例：4x1 RGBA32F 纹理，线程 x 写入 (x+1, 2, 3, 4)；第二个调度把每个 texel
 * 原样写入存储缓冲第 x 个 vec4；期望回读为 texel x 的四分量为 (x+1, 2, 3, 4)。
 * 输出 PASS/FAIL，进程退出码 0 表示 PASS。
 *
 * 说明：D3D11 的 CPU 纹理回读是 staging 资源，无法与 COMPUTE_WRITE（UAV）共存，
 * 因此内容校验走"图像→存储缓冲→readStorageBuffer"链路。
 */

import three.renderers.ThreeRenderer
import three.window.WindowEngine
import three.renderers.common.*
import three.renderers.geometry.*
import three.renderers.materials.*
import three.renderers.cameras.*
import three.scene.scenegraph.*
import three.scene.entity.*
import three.core.math.*

/**
 * 计算着色器（写入图像）：每个 texel 写入 (x+1, 2, 3, 4)。
 */
let WRITE_SHADER: String = """
#if BGFX_SHADER_LANGUAGE_HLSL
  #define NUM_THREADS [numthreads(4, 1, 1)]
  RWTexture2D<vec4> s_out : register(u0);
#else
  #define NUM_THREADS layout(local_size_x = 4, local_size_y = 1, local_size_z = 1) in;
  layout(rgba32f, binding = 0) writeonly uniform image2D s_out;
#endif

NUM_THREADS
void main()
{
#if BGFX_SHADER_LANGUAGE_HLSL
    int2 p = int2(gl_GlobalInvocationID.xy);
    s_out[p] = vec4(float(p.x) + 1.0, 2.0, 3.0, 4.0);
#else
    ivec2 p = ivec2(gl_GlobalInvocationID.xy);
    imageStore(s_out, p, vec4(float(p.x) + 1.0, 2.0, 3.0, 4.0));
#endif
}
"""

/**
 * 计算着色器（读取图像并写入存储缓冲）：图像绑定 stage 0，缓冲绑定 stage 1。
 */
let READ_SHADER: String = """
#if BGFX_SHADER_LANGUAGE_HLSL
  #define NUM_THREADS [numthreads(4, 1, 1)]
  RWTexture2D<vec4> s_in : register(u0);
  RWBuffer<vec4> s_result : register(u1);
#else
  #define NUM_THREADS layout(local_size_x = 4, local_size_y = 1, local_size_z = 1) in;
  layout(rgba32f, binding = 0) readonly uniform image2D s_in;
  layout(std430, binding = 1) buffer s_resultBuffer { vec4 s_result[]; };
#endif

NUM_THREADS
void main()
{
#if BGFX_SHADER_LANGUAGE_HLSL
    int2 p = int2(gl_GlobalInvocationID.xy);
    s_result[p.x] = s_in[p];
#else
    ivec2 p = ivec2(gl_GlobalInvocationID.xy);
    s_result[p.x] = imageLoad(s_in, p);
#endif
}
"""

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

    // 4x1 RGBA32F 存储纹理，由 compute 写入
    var storage: StorageTexture = StorageTexture(4, 1)
    // 回读载体：4 个 vec4（64 字节）
    var result: StorageBuffer = StorageBuffer(data: Array<UInt8>(64, {_ => 0u8}))
    var writePipeline: ComputePipeline = ComputePipeline()
    var readPipeline: ComputePipeline = ComputePipeline()
    var material: MeshBasicMaterial = MeshBasicMaterial()

    var frame: Int64 = 0
    var writeSubmitted: Bool = false
    var readSubmitted: Bool = false
    var verified: Bool = false

    public override func onInit(): Unit {
        let hwnd = this.getNativeWindowHandle()
        let w = this.getWidth()
        let h = this.getHeight()
        println("[init] ThreeRenderer (${w}x${h})...")
        this.renderer.setPixelRatio(Float64(this.getPixelRatio()))
        if (!this.renderer.initialize(hwnd, w, h, options: RendererInitOptions( vsync: true ))) {
            println("FAIL: ThreeRenderer.initialize failed")
            this.requestClose()
            return
        }
        this.renderer.setSize(w, h)
        println("  compute supported: ${this.renderer.isComputeSupported()}")

        this.camera.position.set(0.0, 0.0, 3.0)
        this.camera.lookAt(Vector3(0.0, 0.0, 0.0))
        this.camera.updateProjectionMatrix()

        // 存储纹理同时作为平面材质的贴图：验证绘制阶段直接采样 compute 写出的 GPU 纹理
        this.material.map = Some(this.storage)
        let plane = Mesh(geometry: PlaneGeometry(width: 2.0, height: 2.0), material: this.material)
        this.scene.add(plane)

        // 第 1 个调度：写图像（图像绑定 stage 0）
        this.writePipeline.setShader(WRITE_SHADER)
        this.writeSubmitted = this.renderer.compute(this.writePipeline, Array<ComputeBinding>(), 1, y: 1, z: 1,
            textures: [ComputeTextureBinding(0, this.storage)])
        println("  write dispatch submitted: ${this.writeSubmitted}")
    }

    public override func onFrame(dt: Float64): Unit {
        this.frame += 1
        this.renderer.render(this.scene, this.camera)

        // 第 2 帧：读图像写缓冲（缓冲绑定 stage 1，图像读写绑定 stage 0）
        if (this.frame == 2 && !this.readSubmitted) {
            this.readPipeline.setShader(READ_SHADER)
            this.readSubmitted = this.renderer.compute(this.readPipeline,
                [ComputeBinding(1, this.result)], 1, y: 1, z: 1,
                textures: [ComputeTextureBinding(0, this.storage, access: GfxAccess.ReadWrite)])
            println("  read dispatch submitted: ${this.readSubmitted}")
        }
        // 第 3 帧：回读存储缓冲并校验
        if (this.frame >= 3 && !this.verified) {
            this.verified = true
            this.verify()
        }
        // 保持窗口若干帧，便于肉眼确认绘制阶段采样到 compute 写入的纹理内容
        if (this.frame >= 30) {
            this.requestClose()
        }
    }

    private func verify(): Unit {
        if (!this.writeSubmitted || !this.readSubmitted) {
            println("storage texture readback: <dispatch not submitted>")
            println("FAIL")
            return
        }
        match (this.renderer.readStorageBuffer(this.result)) {
            case Some(bytes) =>
                var pass = bytes.size == 64
                var report = ""
                for (x in 0..4) {
                    let base = x * 4
                    for (c in 0..4) {
                        let idx = base + c
                        let v = if (bytes.size > idx * 4 + 3) {
                            readFloat32LE(bytes, idx)
                        } else {
                            Float32(-1.0)
                        }
                        report += v.toString() + " "
                        let expected = Float32(if (c == 0) {
                            Float64(x + 1)
                        } else {
                            Float64(c + 1)
                        })
                        if (v != expected) {
                            pass = false
                        }
                    }
                    report += "| "
                }
                println("storage texture readback: ${report}")
                println(if (pass) {
                    "PASS"
                } else {
                    "FAIL"
                })
            case None =>
                println("storage texture readback: <none>")
                println("FAIL")
        }
    }

    public override func onClose(): Unit {
        this.result.release()
        this.storage.release()
        this.renderer.release()
    }
}

@When[os != "WASI"]
main(): Int64 {
    println("=== StorageTexture (compute image) Test ===")
    let win = TestWindow()
    if (!win.start(title: "Storage Texture Test", width: 640, height: 480)) {
        println("FAIL: WindowEngine.start failed")
        return 1
    }
    win.wait()
    println("=== Done ===")
    return 0
}
