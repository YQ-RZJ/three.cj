/**
 * @file DataMapTest
 * @brief test_extras: DataMap 单元测试（纯逻辑，不涉及渲染）
 *
 * 检测 three.renderers.common.DataMap 的字符串键语义：
 * - get 创建/复用同一键的值映射
 * - has 按 key 正确判断
 * - delete 按 key 移除
 */
package test_extras

import std.unittest.*
import std.collection.*
import three.renderers.common.DataMap

public class DataMapTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("DataMapTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_datamap_key_semantics(); () }
            suiteBuilder.add(UnitTestCase.create("test_datamap_key_semantics", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_datamap_key_semantics() {
        let m = DataMap()
        assertEqual("has 初始 false", "true", m.has("a"), false)
        // get 创建并写入值
        let v = m.get("a")
        v.add("k", "v")
        assertEqual("get 后 has true", "true", m.has("a"), true)
        // 再次 get 返回同一映射（键语义正确）
        let again = m.get("a")
        assertEqual("get 复用同一映射", "true", again.contains("k"), true)
        // 未访问的键 has 仍为 false（不再恒 false/恒 true）
        assertEqual("其他键 has false", "true", m.has("b"), false)
        // delete 按 key 移除
        m.delete("a")
        assertEqual("delete 后 has false", "true", m.has("a"), false)
    }
}
