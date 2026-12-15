package sp_texture_compressed

/**
 * sp_texture_compressed 渲染场景：压缩纹理（DDS / BC1(DXT1) + 完整 mip 链）视觉测试，
 * 同时回归 texture.repeat/offset → mapTransform uniform 的 UV 变换链路。
 *
 * 验证目标（对应 BgfxBackend._uploadMaterialTexture 的压缩纹理 + mip 上传路径）：
 * 1. DDSLoader 解析 res/bark1.dds（512x512 DXT1，10 层完整 mip 链）→ CompressedTexture
 *    携带 format=RGB_S3TC_DXT1_Format 且 mipmaps 逐层尺寸/字节数符合 BC1 公式；
 * 2. 渲染端对 CompressedTexture 按 tex.format 映射 bgfx BC1 并上传完整 mip 链
 *    （image 为空、像素全在 mipmaps 中，此前会被判无效而静默不上传）；
 * 3. 画面证据：同一 DDS 贴到 4 块面板，UV 平铺 4 / 4 / 2+offset / 0.5，
 *    由基级到高 mip 逐级采样；若 mip 链缺失或上传失败，面板会变黑或严重闪烁。
 * 4. mapTransform 回归：面板 A 把平铺烘焙进几何 uv（参考），面板 B 用
 *    texture.repeat=(4,4) 走 shader mapTransform——两者画面必须一致；
 *    面板 C 设置 offset=(0.25,0.25) 验证平移分量；面板 D 设置
 *    rotation=30° + center=(0.5,0.5)，验证绕 center 旋转（并对 center 支点做数值断言）。
 *
 * 面板布局（相机 z=7.2 正视）：x = +3.9 / +1.3 / -1.3 / -3.9（本机投影下 +X 在画面左侧），
 * 每块 2.5x2.5，画面左→右依次为 A / B / C / D。
 */

import std.collection.*
import std.math.*
import three.core.math.*
import three.scene.scenegraph.*
import three.scene.entity.Mesh
import three.renderers.materials.*
import three.renderers.geometry.*
import three.renderers.cameras.*
import three.renderers.textures.*
import three.resource.loader.DDSLoader
import three.utils.constants.*

/// 场景中关键对象的引用，供渲染循环使用
public class SceneObjects {
    public var scene: Scene
    public var camera: PerspectiveCamera
    /// 加载 + 断言结果（false 时进程退出码为 1）
    public var valid: Bool

    public init(scene!: Scene, camera!: PerspectiveCamera, valid!: Bool) {
        this.scene = scene
        this.camera = camera
        this.valid = valid
    }
}

/// 加载结果持有者：仓颉闭包不能捕获可变局部变量，用类字段回传
class TexHolder {
    var tex: Option<CompressedTexture> = None
    var error: String = ""
}

/// 从 mip 层 HashMap 读取整数字段
func mipInt(map: HashMap<String, Any>, key: String): Int64 {
    if (let Some(v) <- map.get(key)) {
        match (v) {
            case i: Int64 => return i
            case f: Float64 => return Int64(f)
            case _ => return 0
        }
    }
    return 0
}

/**
 * 断言压缩纹理解析结果：
 * - 尺寸 512x512，format = RGB_S3TC_DXT1_Format
 * - mip 层数等于完整链长度（512 → 10 层）
 * - 每层字节数 = ceil(w/4)*ceil(h/4)*8（BC1 每 4x4 块 8 字节）
 */
func validateCompressedTex(tex: CompressedTexture): Bool {
    var ok = true
    println("  [assert] DDS: ${tex.width}x${tex.height} format=${tex.format} " +
        "expect=${RGB_S3TC_DXT1_Format}(RGB_S3TC_DXT1_Format)")
    if (tex.width != 512 || tex.height != 512) {
        println("    FAIL: 期望尺寸 512x512，实际 ${tex.width}x${tex.height}")
        ok = false
    }
    if (tex.format != RGB_S3TC_DXT1_Format) {
        println("    FAIL: 期望 BC1/DXT1 格式常量 ${RGB_S3TC_DXT1_Format}")
        ok = false
    }
    let expectChain = TextureUtils.fullMipChainLength(tex.width, tex.height)
    println("  [assert] mipmaps=${tex.mipmaps.size} expect=${expectChain}")
    if (tex.mipmaps.size != expectChain) {
        println("    FAIL: mip 层数不足，渲染端将退回只传基级（hasMips=false）")
        ok = false
    }
    var total: Int64 = 0
    for (i in 0..tex.mipmaps.size) {
        match (tex.mipmaps[i]) {
            case hm: HashMap<String, Any> =>
                let w = mipInt(hm, "width")
                let h = mipInt(hm, "height")
                var bytes = 0
                if (let Some(d) <- hm.get("data")) {
                    match (d) {
                        case arr: Array<UInt8> => bytes = arr.size
                        case _ => ()
                    }
                }
                let expectBytes = ((w + 3) / 4) * ((h + 3) / 4) * 8
                total += bytes
                println("    mip${i}: ${w}x${h} bytes=${bytes} expect=${expectBytes}")
                if (bytes != expectBytes) {
                    println("    FAIL: mip${i} 字节数不符")
                    ok = false
                }
            case _ =>
                println("    FAIL: mip${i} 不是 HashMap 层数据")
                ok = false
        }
    }
    println("  [assert] mip 链总字节=${total}（DDS 文件 174904 = 128 头 + ${total}）")
    return ok
}

/// 以已加载纹理为源构造一块面板。
/// uvTiles > 1 时把平铺烘焙进几何 uv 属性（mapTransform 参考组）；
/// texRepeat/texOffset/rotation/center 走 texture 字段 → 后端 mapTransform uniform。
func makePanel(src: CompressedTexture, uvTiles: Float64, texRepeat: Float64, texOffset: Float64,
    texRotation!: Float64 = 0.0, texCenter!: Float64 = 0.0): Mesh {
    let t = CompressedTexture(Array<UInt8>(0, { _ => 0u8 }), src.width, src.height, format: src.format)
    // Texture.copy 会同步 image/mipmaps/format/采样状态
    t.copy(src)
    t.needsUpdate = true
    if (texRepeat != 1.0) {
        t.repeat.set(texRepeat, texRepeat)
    }
    if (texOffset != 0.0) {
        t.offset.set(texOffset, texOffset)
    }
    if (texRotation != 0.0) {
        t.rotation = texRotation
        t.center.set(texCenter, texCenter)
    }

    let geom = PlaneGeometry(width: 2.5, height: 2.5)
    if (uvTiles != 1.0) {
        if (let Some(uv) <- geom.getAttribute("uv")) {
            for (i in 0..uv.array.size) {
                uv.array[i] = uv.array[i] * uvTiles
            }
            uv.markNeedsUpdate()
        }
    }

    let mat = MeshBasicMaterial()
    mat.map = Some(t)
    return Mesh(geometry: geom, material: mat)
}

/// 创建场景：3 块 DDS 压缩纹理面板 + 正视相机
public func createScene(width: Int32, height: Int32): SceneObjects {
    let scene = Scene()
    scene.name = "CompressedTextureScene"

    let aspect = Float64(width) / Float64(if (height > 1) { height } else { 1i32 })
    let camera = PerspectiveCamera(fov: 50.0, aspect: aspect, near: 0.1, far: 100.0)
    camera.position.set(0.0, 0.0, 7.2)
    camera.lookAt(Vector3(0.0, 0.0, 0.0))
    camera.name = "FrontCamera"

    // ---- 同步加载 DDS（CompressedTextureLoader.load 内部同步完成 File.readFrom + parse + onLoad） ----
    let holder = TexHolder()
    println("  加载 res/bark1.dds (DXT1 512x512 mip) ...")
    DDSLoader().load("res/bark1.dds", { result =>
        match (result) {
            case t: CompressedTexture => holder.tex = Some(t)
            case _ => holder.error = "onLoad 参数不是 CompressedTexture"
        }
    }, { _ => () }, { err => holder.error = err })

    var valid = false
    let src: Option<CompressedTexture> = holder.tex
    if (holder.error != "") {
        println("  FAIL: DDS 加载失败: ${holder.error}")
    } else if (let Some(loaded) <- src) {
        valid = validateCompressedTex(loaded)
    } else {
        println("  FAIL: DDS 加载后未拿到 CompressedTexture")
    }

    // ---- 4 块面板（墙面左→右 A / B / C / D） ----
    // A: 几何 uv 烘焙平铺 4（参考组）
    // B: texture.repeat=(4,4) —— 走 mapTransform，画面应与 A 一致
    // C: texture.repeat=(2,2) + offset=(0.25,0.25) —— 验证平移分量
    // D: texture.repeat=(0.5,0.5) + rotation=PI/6 + center=(0.5,0.5) —— 验证绕 center 旋转/缩放
    let xs = [3.9, 1.3, -1.3, -3.9]
    let names = ["A_uvBaked4", "B_repeat4", "C_repeat2_offset", "D_repeat0.5_rot30"]
    let uvTilesList = [4.0, 1.0, 1.0, 1.0]
    let repeatList = [1.0, 4.0, 2.0, 0.5]
    let offsetList = [0.0, 0.0, 0.25, 0.0]
    let rotationList = [0.0, 0.0, 0.0, PI / 6.0]
    for (i in 0..4) {
        if (let Some(loaded) <- src) {
            let panel = makePanel(loaded, uvTilesList[i], repeatList[i], offsetList[i],
                texRotation: rotationList[i], texCenter: 0.5)
            panel.position.set(xs[i], 0.0, 0.0)
            panel.name = "Panel_${names[i]}"
            scene.add(panel)
            println("  面板${i}(${names[i]}): uv平铺=${uvTilesList[i]} repeat=${repeatList[i]} " +
                "offset=${offsetList[i]} rotation=${rotationList[i]} mipmaps=${loaded.mipmaps.size}")
        }
    }

    // ---- 数值断言：center 必须是缩放/旋转支点（Matrix3.setUvTransform 修正的回归保护） ----
    if (let Some(loaded) <- src) {
        let probe = CompressedTexture(Array<UInt8>(0, { _ => 0u8 }), loaded.width, loaded.height,
            format: loaded.format)
        probe.repeat.set(2.0, 2.0)
        probe.offset.set(0.25, 0.25)
        probe.rotation = PI / 6.0
        probe.center.set(0.5, 0.5)
        let pivot = Vector2(0.0, 0.0)
        probe.transformUv(Vector2(0.5, 0.5), pivot)
        // 支点经 S·R·(uv-c)+c+t 后应映射到 center+offset = (0.75, 0.75)
        let pivotOk = abs(pivot.x - 0.75) < 1e-6 && abs(pivot.y - 0.75) < 1e-6
        // 再取 (1,0)：x' = sx(c*0.5 - s*(-0.5)) + 0.75 = c + s + 0.75；y' = sy(s*0.5 + c*(-0.5)) + 0.75 = s - c + 0.75
        let c30 = cos(PI / 6.0)
        let s30 = sin(PI / 6.0)
        let p2 = Vector2(0.0, 0.0)
        probe.transformUv(Vector2(1.0, 0.0), p2)
        let rotOk = abs(p2.x - (c30 + s30 + 0.75)) < 1e-6 && abs(p2.y - (s30 - c30 + 0.75)) < 1e-6
        println("  [assert] uvTransform pivot=(${pivot.x},${pivot.y}) expect=(0.75,0.75) -> " +
            (if (pivotOk) { "OK" } else { "FAIL" }))
        println("  [assert] uvTransform rot(1,0)=(${p2.x},${p2.y}) expect=(${c30 + s30 + 0.75},${s30 - c30 + 0.75}) -> " +
            (if (rotOk) { "OK" } else { "FAIL" }))
        if (!pivotOk || !rotOk) {
            valid = false
        }
    }

    let resultText = if (valid) { "PASS" } else { "FAIL" }
    println("  场景创建成功: ${scene.name}，加载/断言结果: ${resultText}")
    println("")
    return SceneObjects(scene: scene, camera: camera, valid: valid)
}
