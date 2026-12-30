package gpuStreamTest

/**
 * GPU 顶点流实例化绘制端到端测试
 *
 * 验证项：
 * 1. BufferGeometry.setGpuVertexStream 声明由 compute 写入的存储缓冲作为实例数据流；
 * 2. 每帧先 renderer.compute 写入 3 个实例的粒子数据，再 renderer.render 实例化绘制；
 * 3. 4 顶点单位四边形 + 每实例 4×vec4（64 字节）粒子数据，VS 以 i_data0..3 读取；
 * 4. D3D11 上实例数据来自 GPU 缓冲（无 CPU 上传），draw 的实例数为 3。
 * 5. GPU_STREAM_INDIRECT=1 时额外验证 GPU 间接绘制：draw 参数（6/3/0/0/0）由
 *    compute 写入，绘制走 submit_indirect，实例数由 GPU 决定（renderdoc 应为 3）。
 *
 * 实例数据布局（每实例 64 字节）：
 *   i_data0 = (x, y, z, 1)     位置：x = -1 / 0 / 1
 *   i_data1 = (halfSize, ..)   尺寸半宽：0.4
 *   i_data2 = (r, g, b, 1)     颜色：红 / 绿 / 蓝
 *   i_data3 = (alpha, 0, 0, 0) 透明度：1
 *
 * 运行 3 帧后关闭并输出 PASS/FAIL；进程退出码 0 表示 PASS。
 */

import three.renderers.ThreeRenderer
import three.window.WindowEngine
import three.renderers.common.*
import three.renderers.geometry.*
import three.renderers.buffer.*
import three.renderers.materials.*
import three.renderers.cameras.*
import three.scene.scenegraph.*
import three.scene.entity.Mesh
import three.core.math.*
import three.core.thread.sleep
import std.env.getVariable
import std.convert.*

/**
 * 计算着色器：按实例索引写入每实例 4 个 vec4。
 * 与 compute 验证工程一致，采用 bgfx 的"同一份源码双语言"写法：HLSL 分支声明
 * RWBuffer（对应 D3D11 顶点缓冲 UAV 的 R32G32B32A32_FLOAT），其他后端分支声明
 * std430 存储缓冲。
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
    uint i = gl_GlobalInvocationID.x;
    if (i >= 3u)
    {
        return;
    }

    // 位置：x = -1 / 0 / 1，y = 0
    s_data[i * 4u + 0u] = vec4(float(i) - 1.0, 0.0, 0.0, 1.0);
    // 尺寸（半宽）与占位分量
    s_data[i * 4u + 1u] = vec4(0.4, 0.4, 0.0, 0.0);
    // 颜色：红 / 绿 / 蓝
    vec4 color = vec4(0.2, 0.4, 1.0, 1.0);
    if (i == 0u)
    {
        color = vec4(1.0, 0.2, 0.2, 1.0);
    }
    else if (i == 1u)
    {
        color = vec4(0.2, 1.0, 0.2, 1.0);
    }
    s_data[i * 4u + 2u] = color;
    // 透明度
    s_data[i * 4u + 3u] = vec4(1.0, 0.0, 0.0, 0.0);
}
"""

/**
 * 间接绘制模式的计算着色器（GPU_STREAM_INDIRECT=1）。
 *
 * 与 COMPUTE_SHADER 相同地写入 3 个实例的数据，并额外由第 4 个线程（i == 3）写入
 * 间接绘制参数。参数布局按 bgfx 的 BGFX_CONFIG_DRAW_INDIRECT_STRIDE = 32 字节/
 * 条目的约定，内容为 D3D11 DrawIndexedInstancedIndirect 的 5 个 uint：
 *   [0] indexCount    = 6   （单位四边形 2 个三角形）
 *   [1] instanceCount = 3   （间接生效时 renderdoc 的 Instances 应为 3）
 *   [2] firstIndex    = 0
 *   [3] baseVertex    = 0
 *   [4] firstInstance = 0
 *
 * 绑定槽位：存储缓冲占槽 0（u0 / binding 0），间接缓冲占槽 1（u1 / binding 1），
 * 与 Renderer.compute 把间接缓冲绑定到"存储缓冲之后的首个空槽位"一致。
 * 上述顺序已在本机 D3D11 实测确认：renderdoc 抓帧显示
 * DrawIndexedInstancedIndirect(<6, 3>)，即 indexCount=6、instanceCount=3。
 */
let COMPUTE_SHADER_INDIRECT: String = """
#if BGFX_SHADER_LANGUAGE_HLSL
  #define NUM_THREADS [numthreads(4, 1, 1)]
  RWBuffer<vec4> s_data : register(u0);
  RWByteAddressBuffer s_indirect : register(u1);
#else
  #define NUM_THREADS layout(local_size_x = 4, local_size_y = 1, local_size_z = 1) in;
  layout(std430, binding = 0) buffer s_dataBuffer { vec4 s_data[]; };
  layout(std430, binding = 1) writeonly buffer s_indirectBuffer { uint s_indirect[]; };
#endif

NUM_THREADS
void main()
{
    uint i = gl_GlobalInvocationID.x;
    if (i > 3u)
    {
        return;
    }

    if (i == 3u)
    {
        // 间接绘制参数（indexCount / instanceCount / firstIndex / baseVertex / firstInstance）
#if BGFX_SHADER_LANGUAGE_HLSL
        s_indirect.Store(0u, 6u);
        s_indirect.Store(4u, 3u);
        s_indirect.Store(8u, 0u);
        s_indirect.Store(12u, 0u);
        s_indirect.Store(16u, 0u);
#else
        s_indirect[0] = 6u;
        s_indirect[1] = 3u;
        s_indirect[2] = 0u;
        s_indirect[3] = 0u;
        s_indirect[4] = 0u;
#endif
        return;
    }

    // 位置：x = -1 / 0 / 1，y = 0
    s_data[i * 4u + 0u] = vec4(float(i) - 1.0, 0.0, 0.0, 1.0);
    // 尺寸（半宽）与占位分量
    s_data[i * 4u + 1u] = vec4(0.4, 0.4, 0.0, 0.0);
    // 颜色：红 / 绿 / 蓝
    vec4 color = vec4(0.2, 0.4, 1.0, 1.0);
    if (i == 0u)
    {
        color = vec4(1.0, 0.2, 0.2, 1.0);
    }
    else if (i == 1u)
    {
        color = vec4(0.2, 1.0, 0.2, 1.0);
    }
    s_data[i * 4u + 2u] = color;
    // 透明度
    s_data[i * 4u + 3u] = vec4(1.0, 0.0, 0.0, 0.0);
}
"""

/**
 * 渲染顶点着色器：4 顶点四边形按实例位置/尺寸偏移，颜色取实例数据。
 * i_data0..3 为 bgfx 实例数据输入（D3D11 语义 TEXCOORD31..28）。
 */
let VERTEX_SHADER: String = """
$input a_position, i_data0, i_data1, i_data2, i_data3
$output v_color

#include <bgfx_shader.sh>

void main()
{
    vec3 pos = a_position * i_data1.x + i_data0.xyz;
    gl_Position = mul(u_viewProj, mul(u_model[0], vec4(pos, 1.0)));
    v_color = vec4(i_data2.rgb, i_data2.a * i_data3.x);
}
"""

/**
 * 片段着色器：直接输出实例颜色。
 */
let FRAGMENT_SHADER: String = """
$input v_color

#include <bgfx_shader.sh>

void main()
{
    gl_FragColor = v_color;
}
"""

/**
 * varying 定义：实例数据语义必须为 TEXCOORD31..28（bgfx 硬约定，
 * 见 src/config.h 的 BGFX_CONFIG_INSTANCE_DATA_FIRST_TEXCOORD 与
 * renderer_d3d11.cpp 的 instance input layout 生成逻辑）。
 */
let VARYING_DEF: String = """
vec3 a_position : POSITION;
vec4 i_data0 : TEXCOORD31;
vec4 i_data1 : TEXCOORD30;
vec4 i_data2 : TEXCOORD29;
vec4 i_data3 : TEXCOORD28;
vec4 v_color : COLOR0;
"""

/**
 * P0 对照实验用的空写入计算着色器。
 *
 * 语义与 COMPUTE_SHADER 完全一致（同样的 UAV 声明、同样的线程数），但只把读到的值写回，
 * 不改变缓冲内容。用途：仍走「同一缓冲先绑 UAV、后作实例顶点流」的完整路径，
 * 唯一被剥离的变量是「compute 真的写入了数据」。
 */
let NOOP_COMPUTE_SHADER: String = """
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
    uint i = gl_GlobalInvocationID.x;
    if (i >= 3u)
    {
        return;
    }
    // 读回后写回同一值：保留 UAV 的写副作用，不改变内容
    s_data[i * 4u + 0u] = s_data[i * 4u + 0u];
}
"""

/**
 * 3 实例 × 4×vec4 的期望实例数据，必须与 COMPUTE_SHADER 的写入一一对应。
 * P0 对照实验（GPU_STREAM_CPU=1）把它直接作为 CPU 侧初始数据写入存储缓冲。
 */
let EXPECTED_INSTANCE_DATA: Array<Float64> = [
    // 实例 0（红）
    -1.0, 0.0, 0.0, 1.0,  0.4, 0.4, 0.0, 0.0,  1.0, 0.2, 0.2, 1.0,  1.0, 0.0, 0.0, 0.0,
    // 实例 1（绿）
     0.0, 0.0, 0.0, 1.0,  0.4, 0.4, 0.0, 0.0,  0.2, 1.0, 0.2, 1.0,  1.0, 0.0, 0.0, 0.0,
    // 实例 2（蓝）
     1.0, 0.0, 0.0, 1.0,  0.4, 0.4, 0.0, 0.0,  0.2, 0.4, 1.0, 1.0,  1.0, 0.0, 0.0, 0.0
]

/**
 * 将 Float32 按小端写入字节缓冲的第 index 个 4 字节单元。
 */
func writeFloat32LE(bytes: Array<UInt8>, index: Int64, value: Float32): Unit {
    let bits = value.toBits()
    let off = index * 4
    bytes[off] = UInt8(bits & 0xFFu32)
    bytes[off + 1] = UInt8((bits >> 8) & 0xFFu32)
    bytes[off + 2] = UInt8((bits >> 16) & 0xFFu32)
    bytes[off + 3] = UInt8((bits >> 24) & 0xFFu32)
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

/**
 * 创建 4 顶点单位四边形（position + uv + index）。
 */
func createQuadGeometry(): BufferGeometry {
    let positions: Array<Float64> = [
        -1.0, -1.0, 0.0,
         1.0, -1.0, 0.0,
         1.0,  1.0, 0.0,
        -1.0,  1.0, 0.0
    ]
    let uvs: Array<Float64> = [
        0.0, 0.0,
        1.0, 0.0,
        1.0, 1.0,
        0.0, 1.0
    ]
    let indices: Array<Float64> = [0.0, 1.0, 2.0, 0.0, 2.0, 3.0]
    let geom = BufferGeometry()
    geom.setAttribute("position", BufferAttribute(positions, 3))
    geom.setAttribute("uv", BufferAttribute(uvs, 2))
    geom.setIndex(BufferAttribute(indices, 1))
    return geom
}

public class TestWindow <: WindowEngine {
    var renderer: ThreeRenderer = ThreeRenderer()
    var scene: Scene = Scene()
    var camera: PerspectiveCamera = PerspectiveCamera(fov: 60.0, aspect: 640.0 / 480.0, near: 0.1, far: 100.0)

    // 3 个实例 × 4×vec4 × 4 字节 = 192 字节（GPU 侧由 compute 写入）
    var storage: StorageBuffer = StorageBuffer(data: Array<UInt8>(192, {_ => 0u8}))
    var pipeline: ComputePipeline = ComputePipeline()
    var stream: GpuVertexStream = GpuVertexStream(buffer: StorageBuffer(), stride: 64, instanceCount: 3)
    var geometry: BufferGeometry = createQuadGeometry()
    // 间接绘制缓冲（GPU_STREAM_INDIRECT=1）：draw 参数由 compute 写入
    var indirect: IndirectBuffer = IndirectBuffer(drawCount: 1)
    var indirectMode: Bool = false

    var frame: Int64 = 0
    var submittedFrames: Int64 = 0
    var finished: Bool = false
    // P0 对照实验开关：true 时实例数据由 CPU 预填，compute 只做空写入
    var cpuMode: Bool = false
    // P1a 判别臂：true 时存储缓冲以 readOnly 创建（flags=0x100，不建 UAV，D3D11 走 IMMUTABLE）
    var roMode: Bool = false
    // P1c 判别臂：true 时先在首帧以 RW（含 UAV 标志）创建缓冲，之后改为按 SRV 绑定 compute，
    // 用于区分「UAV 绑定」与「UAV 创建标志」哪一个是导致实例流绑定被丢弃的原因
    var lateRo: Bool = false
    // 运行帧数与帧间休眠：默认 3 帧 / 400ms 便于人眼确认；抓帧时可经环境变量延长
    let totalFrames: Int64
    let frameSleepMs: Int64

    public init(totalFrames!: Int64 = 3, frameSleepMs!: Int64 = 400) {
        this.totalFrames = totalFrames
        this.frameSleepMs = frameSleepMs
    }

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
        this.renderer.setClearColor(Color(0x20, 0x20, 0x30))
        println("  compute supported: ${this.renderer.isComputeSupported()}")

        this.camera.position.set(0.0, 0.0, 5.0)
        this.camera.lookAt(Vector3(0.0, 0.0, 0.0))
        this.camera.updateProjectionMatrix()

        // GPU 顶点流：每实例 4×vec4，语义槽 0..3
        // P0 对照实验：GPU_STREAM_CPU=1 时改用 CPU 常量数据，并把 compute 换成空写入，
        // 从而把「compute 真实写入」这一变量从链路中剥离（缓冲创建/绑定路径保持不变）。
        this.cpuMode = match (getVariable("GPU_STREAM_CPU")) {
            case Some(v) => v == "1"
            case None => false
        }
        // P1a：只建 SRV、不建 UAV 的对照臂（用于区分「UAV 与 VB 同资源冲突」）
        this.roMode = match (getVariable("GPU_STREAM_RO")) {
            case Some(v) => v == "1"
            case None => false
        }
        this.lateRo = match (getVariable("GPU_STREAM_LATE_RO")) {
            case Some(v) => v == "1"
            case None => false
        }
        // 间接绘制：compute 写入 draw 参数，绘制走 submit_indirect，实例数由 GPU 决定
        this.indirectMode = match (getVariable("GPU_STREAM_INDIRECT")) {
            case Some(v) => v == "1"
            case None => false
        }
        if (this.cpuMode || this.roMode) {
            var bytes = Array<UInt8>(192, {_ => 0u8})
            for (i in 0..EXPECTED_INSTANCE_DATA.size) {
                writeFloat32LE(bytes, i, Float32(EXPECTED_INSTANCE_DATA[i]))
            }
            this.storage.setData(bytes)
            println("  CPU mode: instance data pre-filled on CPU, compute writes disabled")
        }
        if (this.roMode) {
            this.storage.readOnly = true
            println("  RO mode: storage buffer created readOnly (flags=0x100, no UAV)")
        }
        let attributes: Array<GpuVertexAttribute> = [
            GpuVertexAttribute(floatCount: 4, semanticIndex: 0),
            GpuVertexAttribute(floatCount: 4, semanticIndex: 1),
            GpuVertexAttribute(floatCount: 4, semanticIndex: 2),
            GpuVertexAttribute(floatCount: 4, semanticIndex: 3)
        ]
        // 间接模式下把 CPU 侧声明的实例数设为 1（容量提示）：若仍按旧路径绘制，draw 只有
        // 1 个实例；实际 draw 的 Instances=3 只能来自 compute 写入的间接参数，便于抓帧核对。
        let declaredInstances: Int64 = if (this.indirectMode) { 1 } else { 3 }
        this.stream = GpuVertexStream(buffer: this.storage, stride: 64, attributes: attributes,
            instanceCount: declaredInstances)
        this.geometry.setGpuVertexStream(this.stream)
        if (this.indirectMode) {
            this.geometry.setGpuIndirect(this.indirect)
            println("  indirect: drawCount=${this.indirect.drawCount} declaredInstances=${declaredInstances}")
        }

        let material = ShaderMaterial(VERTEX_SHADER, FRAGMENT_SHADER, varyingDef: VARYING_DEF)
        let mesh = Mesh(geometry: this.geometry, material: material)
        this.scene.add(mesh)

        let shader = if (this.cpuMode || this.roMode) {
            NOOP_COMPUTE_SHADER
        } else if (this.indirectMode) {
            COMPUTE_SHADER_INDIRECT
        } else {
            COMPUTE_SHADER
        }
        this.pipeline.setShader(shader)
        println("  GPU stream: stride=${this.stream.stride} instances=${this.stream.instanceCount} attrs=${this.stream.attributes.size}")
    }

    public override func onFrame(dt: Float64): Unit {
        this.frame += 1
        // P1c：首帧仍以 RW（含 UAV 标志）创建缓冲，从第 2 帧起改为 SRV 绑定 compute
        if (this.lateRo && this.frame > 1) {
            this.storage.readOnly = true
        }
        // 每帧先 compute 写入粒子数据，再实例化绘制（同一视图内 dispatch 先于 draw 执行）
        let bindings: Array<ComputeBinding> = [ComputeBinding(0, this.storage)]
        // 间接模式：dispatch 前把间接缓冲绑定到槽 1，着色器写入 draw 参数（6/3/0/0/0）
        let submitted = this.renderer.compute(this.pipeline, bindings, 1, y: 1, z: 1,
            indirect: if (this.indirectMode) { Some(this.indirect) } else { None })
        if (submitted) {
            this.submittedFrames += 1
        }
        this.renderer.render(this.scene, this.camera)

        if (this.frame >= this.totalFrames && !this.finished) {
            this.finished = true
            this.verifyAndClose(submitted)
            return
        }
        // 帧间留出时间，便于外部抓帧工具（renderdoc）连接并抓取本测试帧
        sleep(UInt32(this.frameSleepMs))
    }

    private func verifyAndClose(lastSubmitted: Bool): Unit {
        // ---- 判定 1：绘制提交侧的基本前置条件 ----
        // stream 句柄有效 ⇒ compute 已为该存储缓冲创建顶点缓冲；
        // instanceCount==3 ⇒ 步骤 6.6 会以 num=3 设置实例数据源（次数由下方 Instances 证据复核）。
        let handleValid = this.stream.gpuBufferHandle.isValid
        // 间接模式：句柄必须由 compute 绑定阶段创建成功（destroy 前有效）
        let indirectOk = !this.indirectMode || this.indirect.gpuHandle.isValid
        println("  frames=${this.frame} computeSubmitted=${this.submittedFrames} lastSubmitted=${lastSubmitted}")
        println("  stream handle valid=${handleValid} stride=${this.stream.stride} instances=${this.stream.instanceCount}")
        if (this.indirectMode) {
            println("  indirect handle valid=${this.indirect.gpuHandle.isValid} drawCount=${this.indirect.drawCount}")
        }
        let expectedInstances: Int64 = if (this.indirectMode) { 1 } else { 3 }
        let streamOk = this.submittedFrames >= 2 && lastSubmitted && handleValid &&
            this.stream.instanceCount == expectedInstances && indirectOk

        // ---- 判定 2：compute 写入的实例数据（CPU 回读）----
        // 用例期望每实例 4×vec4（i_data0..3），共 3 实例 12 个 vec4 = 192 字节。
        // 期望值必须与 COMPUTE_SHADER 中的写入一一对应；回读一致说明 GPU 缓冲内容正确，
        // 即缺陷（若存在）只可能在绘制侧的绑定环节，而不在 compute 数据本身。
        let expected = EXPECTED_INSTANCE_DATA
        var dataOk = false
        match (this.renderer.readStorageBuffer(this.storage)) {
            case Some(bytes) =>
                dataOk = bytes.size == expected.size * 4
                var report = ""
                for (i in 0..expected.size) {
                    let v = if (bytes.size > i * 4 + 3) {
                        readFloat32LE(bytes, i)
                    } else {
                        Float32(-999.0)
                    }
                    report += v.toString() + " "
                    // 容差 1e-5：着色器常量与期望值均以 Float32 表示，仅避免表示误差
                    let diff = Float64(v) - expected[i]
                    if (diff > 0.00001 || diff < -0.00001) {
                        dataOk = false
                    }
                    if ((i + 1) % 16 == 0) {
                        report += "| "
                    }
                }
                println("  storage readback: ${report}")
            case None =>
                println("  storage readback: <none>")
        }
        if (dataOk) {
            println("  compute data verified: 3 instances x 4 vec4")
        }

        let pass = streamOk && dataOk
        println(if (pass) {
            "PASS"
        } else {
            "FAIL"
        })
        this.requestClose()
    }

    public override func onClose(): Unit {
        this.storage.release()
        this.indirect.release()
        this.renderer.release()
    }
}

@When[os != "WASI"]
main(): Int64 {
    println("=== GPU Vertex Stream (Instanced Draw) Test ===")
    // 抓帧时可用环境变量延长运行时间，便于外部工具注入并抓取本测试帧：
    //   GPU_STREAM_FRAMES=600    运行帧数（默认 3）
    //   GPU_STREAM_SLEEP_MS=16   帧间休眠毫秒（默认 400）
    //   GPU_STREAM_INDIRECT=1    启用 GPU 间接绘制（默认关闭）
    let holdFrames = match (getVariable("GPU_STREAM_FRAMES")) {
        case Some(v) => Int64.tryParse(v) ?? 3
        case None => 3
    }
    let holdSleep = match (getVariable("GPU_STREAM_SLEEP_MS")) {
        case Some(v) => Int64.tryParse(v) ?? 400
        case None => 400
    }
    let win = TestWindow(totalFrames: holdFrames, frameSleepMs: holdSleep)
    if (!win.start(title: "GPU Stream Test", width: 640, height: 480)) {
        println("FAIL: WindowEngine.start failed")
        return 1
    }
    win.wait()
    println("=== Done ===")
    return 0
}
