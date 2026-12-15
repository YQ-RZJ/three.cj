/**
 * @file PostProcessingTest
 * @brief test_extras: 核心后处理框架 pass 单元测试（纯逻辑，不涉及 GPU）
 *
 * 覆盖 renderers-shell-completion Task 12.4：
 * - OutputPass 默认与自定义 toneMapping/exposure/sRGB 与 customToneParams
 * - Pass 基类标志默认值（isPass/enabled/needsSwap/clear/renderToScreen）
 * - RenderPass/ClearPass/ShaderPass/SavePass/MaskPass/ClearMaskPass 的构造参数与标志位
 * 各构造均为 GPU-free（RT 与 shader 编译均懒创建），可无头验证。
 * 注：具体效果 pass 已迁至 test/windows 各测试项目（如 ssr/gtao/sao/ssao/taa），不在本套件覆盖范围。
 */
package test_extras

import std.unittest.*
import three.renderers.postprocessing.OutputPass
import three.renderers.postprocessing.Pass
import three.renderers.postprocessing.RenderPass
import three.renderers.postprocessing.ClearPass
import three.renderers.postprocessing.ShaderPass
import three.renderers.postprocessing.SavePass
import three.renderers.postprocessing.MaskPass
import three.renderers.postprocessing.ClearMaskPass
import three.scene.scenegraph.Scene
import three.renderers.cameras.Camera
import three.core.math.Vector4
import three.utils.constants.*

public class PostProcessingTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("PostProcessingTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_outputpass_defaults(); () }
            suiteBuilder.add(UnitTestCase.create("test_outputpass_defaults", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_outputpass_custom(); () }
            suiteBuilder.add(UnitTestCase.create("test_outputpass_custom", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_pass_base_defaults(); () }
            suiteBuilder.add(UnitTestCase.create("test_pass_base_defaults", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_renderpass_basics(); () }
            suiteBuilder.add(UnitTestCase.create("test_renderpass_basics", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_clearpass_params(); () }
            suiteBuilder.add(UnitTestCase.create("test_clearpass_params", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_shaderpass_basics(); () }
            suiteBuilder.add(UnitTestCase.create("test_shaderpass_basics", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_savepass_defaults(); () }
            suiteBuilder.add(UnitTestCase.create("test_savepass_defaults", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_maskpass_flags(); () }
            suiteBuilder.add(UnitTestCase.create("test_maskpass_flags", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_outputpass_defaults() {
        let p = OutputPass()
        assertEqual("默认 toneMapping=ACESFilmicToneMapping", "true", p.toneMapping == ACESFilmicToneMapping, true)
        assertEqual("默认 exposure=1.0", "true", p.exposure == 1.0, true)
        assertEqual("默认 sRGB=true", "true", p.sRGB, true)
        let cp = p.customToneParams
        assertEqual("customToneParams 默认 (1,1,1,1)", "true",
            cp.x == 1.0 && cp.y == 1.0 && cp.z == 1.0 && cp.w == 1.0, true)
    }

    func test_outputpass_custom() {
        let p = OutputPass(toneMapping: NoToneMapping, exposure: 2.5, sRGB: false)
        assertEqual("自定义 toneMapping=NoToneMapping", "true", p.toneMapping == NoToneMapping, true)
        assertEqual("自定义 exposure=2.5", "true", p.exposure == 2.5, true)
        assertEqual("自定义 sRGB=false", "true", !p.sRGB, true)
        // customToneParams 可写（仅 CustomToneMapping 时参与 uniform，但字段始终可设置）
        p.customToneParams = Vector4(0.5, 0.6, 0.7, 0.8)
        assertEqual("customToneParams 可写", "true", p.customToneParams.w == 0.8, true)
    }

    func test_pass_base_defaults() {
        let p = Pass()
        assertEqual("Pass.isPass 默认 true", "true", p.isPass, true)
        assertEqual("Pass.enabled 默认 true", "true", p.enabled, true)
        assertEqual("Pass.needsSwap 默认 true", "true", p.needsSwap, true)
        assertEqual("Pass.clear 默认 false", "true", !p.clear, true)
        assertEqual("Pass.renderToScreen 默认 false", "true", !p.renderToScreen, true)
        assertEqual("Pass.quad 未注入前为 None", "true", p.quad.isNone(), true)
    }

    func test_renderpass_basics() {
        let scene = Scene()
        let camera = Camera()
        let p = RenderPass(scene, camera)
        assertEqual("RenderPass.scene 保持引用", "true", p.scene == scene, true)
        assertEqual("RenderPass.camera 保持引用", "true", p.camera == camera, true)
        assertEqual("RenderPass.clearColor 默认 None", "true", p.clearColor.isNone(), true)
        assertEqual("RenderPass.clearAlpha 默认 None", "true", p.clearAlpha.isNone(), true)
        assertEqual("RenderPass.clearDepth 默认 false", "true", !p.clearDepth, true)
        assertEqual("RenderPass.needsSwap 默认 false", "true", !p.needsSwap, true)
        // 可写项
        p.clearColor = Some(0x336699u32)
        p.clearAlpha = Some(0.5)
        p.clearDepth = true
        assertEqual("RenderPass.clearColor 可写", "true", p.clearColor == Some(0x336699u32), true)
        assertEqual("RenderPass.clearAlpha 可写", "true", p.clearAlpha == Some(0.5), true)
        assertEqual("RenderPass.clearDepth 可写", "true", p.clearDepth, true)
    }

    func test_clearpass_params() {
        let p = ClearPass()
        assertEqual("ClearPass.clearColor 默认 0x00000000", "true", p.clearColor == 0x00000000u32, true)
        assertEqual("ClearPass.clearAlpha 默认 0.0", "true", p.clearAlpha == 0.0, true)
        assertEqual("ClearPass.needsSwap 默认 false", "true", !p.needsSwap, true)
        let q = ClearPass(clearColor: 0x336699u32, clearAlpha: 1.0)
        assertEqual("ClearPass 自定义 clearColor", "true", q.clearColor == 0x336699u32, true)
        assertEqual("ClearPass 自定义 clearAlpha", "true", q.clearAlpha == 1.0, true)
    }

    func test_shaderpass_basics() {
        let p = ShaderPass("fxaa")
        assertEqual("ShaderPass.shaderName 保持引用", "true", p.shaderName == "fxaa", true)
        assertEqual("ShaderPass.textureID 默认 tDiffuse", "true", p.textureID == "tDiffuse", true)
        let q = ShaderPass("copy", textureID: "tColor")
        assertEqual("ShaderPass 自定义 textureID", "true", q.textureID == "tColor", true)
    }

    func test_savepass_defaults() {
        let p = SavePass()
        assertEqual("SavePass 构造成功且参与渲染链", "true", p.enabled, true)
        // SavePass 是"旁支保存"：pass 后不交换 buffer，主链 readBuffer 不变
        assertEqual("SavePass.needsSwap 默认 false", "true", !p.needsSwap, true)
    }

    func test_maskpass_flags() {
        let p = MaskPass(Scene(), Camera())
        assertEqual("MaskPass.needsSwap 默认 false", "true", !p.needsSwap, true)
        assertEqual("MaskPass.enabled 默认 true", "true", p.enabled, true)
        let c = ClearMaskPass()
        assertEqual("ClearMaskPass.needsSwap 默认 false", "true", !c.needsSwap, true)
        assertEqual("ClearMaskPass.isPass 默认 true", "true", c.isPass, true)
    }
}
