/**
 * @file LightShadowBiasNodeTest
 * @brief test_j_lights: LightShadow.biasNode 单元测试（纯逻辑，不涉及渲染）
 *
 * 检测 three.renderers.lights.LightShadow.biasNode 能力：
 * - 默认值 None，getEffectiveBias 回退到 bias
 * - biasNode 为 Float64 时覆盖 bias
 * - copy/clone 复制 biasNode
 */
package test_j_lights

import std.unittest.*
import three.renderers.lights.LightShadow
import three.renderers.cameras.Camera

public class LightShadowBiasNodeTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("LightShadowBiasNodeTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_bias_node_default(); () }
            suiteBuilder.add(UnitTestCase.create("test_bias_node_default", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_bias_node_override(); () }
            suiteBuilder.add(UnitTestCase.create("test_bias_node_override", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_bias_node_copy(); () }
            suiteBuilder.add(UnitTestCase.create("test_bias_node_copy", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_bias_node_default() {
        let shadow = LightShadow(Camera())
        assertEqual("biasNode 默认 None", "true", shadow.biasNode.isNone(), true)
        shadow.bias = 0.25
        assertEqual("getEffectiveBias 回退 bias", "true", shadow.getEffectiveBias() == 0.25, true)
    }

    func test_bias_node_override() {
        let shadow = LightShadow(Camera())
        shadow.bias = 0.1
        let override: Any = 0.5
        shadow.biasNode = Some(override)
        assertEqual("biasNode 覆盖 bias", "true", shadow.getEffectiveBias() == 0.5, true)
    }

    func test_bias_node_copy() {
        let shadow = LightShadow(Camera())
        let override: Any = 0.7
        shadow.biasNode = Some(override)
        let cloned = shadow.clone()
        assertEqual("copy 复制 biasNode", "true", cloned.getEffectiveBias() == 0.7, true)
    }
}
