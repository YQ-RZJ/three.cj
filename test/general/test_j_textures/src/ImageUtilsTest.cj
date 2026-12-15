/**
 * @file ImageUtilsTest
 * @brief test_j_textures: ImageUtils 单元测试（纯逻辑，不涉及渲染）
 *
 * 检测 three.renderers.textures.ImageUtils.getDataURL 能力：
 * - 非空字节 → 生成 data:<mime>;base64,... 且不含换行
 * - 空输入 → 返回空串
 * - 自定义 MIME → 前缀正确
 */
package test_j_textures

import std.unittest.*
import three.renderers.textures.ImageUtils

public class ImageUtilsTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("ImageUtilsTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_data_url_png(); () }
            suiteBuilder.add(UnitTestCase.create("test_data_url_png", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_data_url_empty(); () }
            suiteBuilder.add(UnitTestCase.create("test_data_url_empty", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_data_url_custom_mime(); () }
            suiteBuilder.add(UnitTestCase.create("test_data_url_custom_mime", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_data_url_png() {
        // PNG 魔数前 4 字节
        let bytes: Array<UInt8> = [137u8, 80u8, 78u8, 71u8]
        let uri = ImageUtils.getDataURL(bytes)
        assertEqual("非空 data URI 前缀", "true", uri.startsWith("data:image/png;base64,"), true)
        // data URI 必须是单行（Base64 折行已移除）
        assertEqual("无 \\r", "true", uri.contains("\r"), false)
        assertEqual("无 \\n", "true", uri.contains("\n"), false)
    }

    func test_data_url_empty() {
        let bytes = Array<UInt8>(0, {_ => 0u8})
        let uri = ImageUtils.getDataURL(bytes)
        assertEqual("空输入返回空串", "true", uri.isEmpty(), true)
    }

    func test_data_url_custom_mime() {
        let bytes: Array<UInt8> = [1u8, 2u8, 3u8]
        let uri = ImageUtils.getDataURL(bytes, "image/jpeg")
        assertEqual("自定义 MIME 前缀", "true", uri.startsWith("data:image/jpeg;base64,"), true)
    }
}
