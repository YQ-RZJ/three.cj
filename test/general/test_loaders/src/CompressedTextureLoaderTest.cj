/**
 * @file CompressedTextureLoaderTest
 * @brief test_loaders: CompressedTextureLoader 面数与 mip 校验（纯逻辑，不涉及渲染）
 *
 * 覆盖项：
 * - load 不再固定按 cubemap 解析（传入 parse 的 isCubemap 为 false，面数交给容器元数据）
 * - width/height/mipmaps 应用到 CompressedTexture
 * - 只有 1 层 mip 时 minFilter 回退 LinearFilter
 * - parse 返回空 texData 时走 onError，不创建空纹理
 */
package test_loaders

import std.unittest.*
import std.collection.*
import std.fs.*
import three.resource.loader.CompressedTextureLoader
import three.resource.loader.LoadingManager
import three.renderers.textures.CompressedTexture
import three.utils.constants.*

/// 记录 load 传给 parse 的面数参数，并返回可控 texData
public class RecordingCompressedLoader <: CompressedTextureLoader {
    public var lastIsCubemap: Bool = true
    public var failParse: Bool = false

    public init(manager: LoadingManager) {
        super(manager)
    }

    public init() {
        super()
    }

    public override func parse(buffer: Array<UInt8>, isCubemap: Bool): HashMap<String, Any> {
        this.lastIsCubemap = isCubemap
        let texData = HashMap<String, Any>()
        if (this.failParse) { return texData }
        texData.add("width", Int64(4))
        texData.add("height", Int64(4))
        texData.add("format", RGBAFormat)
        texData.add("mipmapCount", Int64(1))
        let mipmaps = ArrayList<Any>()
        let mip = HashMap<String, Any>()
        mip.add("width", Int64(4))
        mip.add("height", Int64(4))
        mip.add("data", Array<UInt8>(8, { _ => 0u8 }))
        mipmaps.add(mip)
        texData.add("mipmaps", mipmaps)
        return texData
    }
}

/// 加载结果与生命周期计数
class CompressedState {
    public var loads: Int64 = 0
    public var errors: Int64 = 0
    public var managerLoads: Int64 = 0
    public var texture: Option<CompressedTexture> = None
}

public class CompressedTextureLoaderTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("CompressedTextureLoaderTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_load_2d_not_forced_cubemap(); () }
            suiteBuilder.add(UnitTestCase.create("test_load_2d_not_forced_cubemap", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_parse_failure_reports_error(); () }
            suiteBuilder.add(UnitTestCase.create("test_parse_failure_reports_error", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_load_2d_not_forced_cubemap() {
        let path = "test_compressed_2d.dds"
        File.writeTo(path, [0x44u8, 0x53u8, 0x44u8, 0x20u8])
        let counter = CompressedState()
        let mgr = LoadingManager(onLoad: Some({ => counter.managerLoads += 1 }))
        let loader = RecordingCompressedLoader(mgr)
        loader.load(path, { res =>
            counter.loads += 1
            match (res) {
                case t: CompressedTexture => counter.texture = Some(t)
                case _ => ()
            }
        }, { _ => () }, { _ => counter.errors += 1 })

        assertEqual("load 传入 isCubemap=false", "true", loader.lastIsCubemap == false, true)
        assertEqual("onLoad 一次", "true", counter.loads == 1 && counter.errors == 0, true)
        assertEqual("manager onLoad 一次", "true", counter.managerLoads == 1, true)
        match (counter.texture) {
            case Some(t) =>
                assertEqual("width 应用", "true", t.width == 4, true)
                assertEqual("height 应用", "true", t.height == 4, true)
                assertEqual("mipmaps 应用", "true", t.mipmaps.size == 1, true)
                // 只有 1 层 mip → 不能用 mipmap 过滤
                assertEqual("minFilter 回退 LinearFilter", "true", t.minFilter == LinearFilter, true)
            case None => assertEqual("纹理返回", "true", false, true)
        }
        let _removed = removeIfExists(path)
    }

    func test_parse_failure_reports_error() {
        let path = "test_compressed_broken.dds"
        File.writeTo(path, [0x00u8, 0x01u8])
        let counter = CompressedState()
        let mgr = LoadingManager(onLoad: Some({ => counter.managerLoads += 1 }))
        let loader = RecordingCompressedLoader(mgr)
        loader.failParse = true
        loader.load(path, { _ => counter.loads += 1 }, { _ => () }, { _ => counter.errors += 1 })

        assertEqual("onLoad 不触发", "true", counter.loads == 0, true)
        assertEqual("onError 一次", "true", counter.errors == 1, true)
        // 失败项也完成计数，manager.onLoad 不会卡住
        assertEqual("manager onLoad 仍触发", "true", counter.managerLoads == 1, true)
        let _removed = removeIfExists(path)
    }
}
