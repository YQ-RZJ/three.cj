/**
 * @file AnimationLoaderTest
 * @brief test_loaders: AnimationLoader 解析失败错误路径（纯逻辑，不涉及渲染）
 *
 * 覆盖项：坏 JSON 时 parseJsonToArray 抛错并由 onError 回传，不再返回空动画数组静默降级。
 */
package test_loaders

import std.unittest.*
import std.fs.*
import three.resource.loader.AnimationLoader

class AnimationLoadState {
    public var loads: Int64 = 0
    public var errors: Int64 = 0
}

public class AnimationLoaderTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("AnimationLoaderTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_bad_json_reports_error(); () }
            suiteBuilder.add(UnitTestCase.create("test_bad_json_reports_error", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_bad_json_reports_error() {
        let path = "test_bad_animation.json"
        File.writeTo(path, "{ not an animation array".toArray())
        let state = AnimationLoadState()
        let loader = AnimationLoader()
        loader.load(path, { _ => state.loads += 1 }, { _ => () }, { _ => state.errors += 1 })

        assertEqual("onError 一次", "true", state.errors == 1, true)
        assertEqual("未回调 onLoad", "true", state.loads == 0, true)
        let _removed = removeIfExists(path)
    }
}
