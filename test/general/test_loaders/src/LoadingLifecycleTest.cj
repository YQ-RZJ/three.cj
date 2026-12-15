/**
 * @file LoadingLifecycleTest
 * @brief test_loaders: 加载失败生命周期与 CubeTextureLoader 统计（纯逻辑，不涉及渲染）
 *
 * 覆盖项：
 * - LoadingManager.itemError 同时派发 onError 并计入完成，onLoad 不会永久卡住
 * - CubeTextureLoader 每个面参与 itemStart/itemEnd 统计
 * - CubeTextureLoader 单面失败时 onError 只上报一次且 onLoad 仍触发
 */
package test_loaders

import std.unittest.*
import std.collection.*
import std.fs.*
import three.resource.loader.LoadingManager
import three.resource.loader.CubeTextureLoader
import three.renderers.textures.CubeTexture

/// 生命周期回调计数容器
class LifecycleCounter {
    public var loads: Int64 = 0
    public var errors: Int64 = 0
    public var progress: Int64 = 0
    public var itemsTotal: Int64 = 0
    public var loaderErrors: Int64 = 0
    public var texture: Option<CubeTexture> = None
}

public class LoadingLifecycleTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("LoadingLifecycleTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_item_error_completes_lifecycle(); () }
            suiteBuilder.add(UnitTestCase.create("test_item_error_completes_lifecycle", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_cube_texture_success(); () }
            suiteBuilder.add(UnitTestCase.create("test_cube_texture_success", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_cube_texture_face_failure(); () }
            suiteBuilder.add(UnitTestCase.create("test_cube_texture_face_failure", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    /// 失败项也计入完成：onError 一次、onLoad 一次，itemsLoaded == itemsTotal
    func test_item_error_completes_lifecycle() {
        let counter = LifecycleCounter()
        let mgr = LoadingManager(
            onLoad: Some({ => counter.loads += 1 }),
            onProgress: Some({ _url, _loaded, total => counter.progress += 1; counter.itemsTotal = total }),
            onError: Some({ _url => counter.errors += 1 })
        )
        mgr.itemStart("bad.json")
        mgr.itemError("bad.json")

        assertEqual("onError 只上报一次", "true", counter.errors == 1, true)
        assertEqual("失败后 onLoad 仍触发", "true", counter.loads == 1, true)
        assertEqual("已加载计数追上总数", "true", counter.progress == 1 && counter.itemsTotal == 1, true)
    }

    /// 6 面全部加载成功：每面各一次进度回调，最终 onLoad 一次
    func test_cube_texture_success() {
        let paths = ArrayList<String>()
        for (i in 0..6) {
            let p = "test_cube_face_${i}.bin"
            File.writeTo(p, [UInt8(i), UInt8(i + 1)])
            paths.add(p)
        }
        let counter = LifecycleCounter()
        let mgr = LoadingManager(
            onLoad: Some({ => counter.loads += 1 }),
            onProgress: Some({ _url, _loaded, _total => counter.progress += 1 }),
            onError: Some({ _url => counter.errors += 1 })
        )
        let loader = CubeTextureLoader(mgr)
        let texture = loader.load(paths.toArray(), { res =>
            match (res) {
                case ct: CubeTexture => counter.texture = Some(ct)
                case _ => ()
            }
        }, { _ => () }, { _ => counter.loaderErrors += 1 })

        assertEqual("6 面参与统计", "true", counter.progress == 6, true)
        assertEqual("manager onLoad 一次", "true", counter.loads == 1, true)
        assertEqual("无错误", "true", counter.errors == 0 && counter.loaderErrors == 0, true)
        assertEqual("纹理返回 6 面", "true", texture.images.size == 6, true)
        for (p in paths) { let _removed = removeIfExists(p) }
    }

    /// 第 4 面缺失：onError 一次，onLoad 仍然触发（不会永久卡住）
    func test_cube_texture_face_failure() {
        let paths = ArrayList<String>()
        for (i in 0..6) {
            let p = "test_cube_fail_${i}.bin"
            if (i != 3) { File.writeTo(p, [UInt8(i)]) }
            paths.add(p)
        }
        let counter = LifecycleCounter()
        let mgr = LoadingManager(
            onLoad: Some({ => counter.loads += 1 }),
            onProgress: Some({ _url, _loaded, _total => counter.progress += 1 }),
            onError: Some({ _url => counter.errors += 1 })
        )
        let loader = CubeTextureLoader(mgr)
        loader.load(paths.toArray(), { _ => () }, { _ => () }, { _ => counter.loaderErrors += 1 })

        assertEqual("onError 只上报一次", "true", counter.errors == 1 && counter.loaderErrors == 1, true)
        assertEqual("失败后 onLoad 仍触发", "true", counter.loads == 1, true)
        // 6 面均已 itemStart：失败面 + 剩余面完成计数，itemsLoaded 追上 itemsTotal
        assertEqual("6 面计数闭合", "true", counter.progress == 6, true)
        for (p in paths) { let _removed = removeIfExists(p) }
    }
}
