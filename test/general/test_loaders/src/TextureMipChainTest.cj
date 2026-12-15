/**
 * @file TextureMipChainTest
 * @brief test_loaders: 渲染端 mip 链装配工具（纯逻辑，不涉及 GPU）
 *
 * 覆盖项：
 * - TextureUtils.collectMipLevelBytes：压缩纹理从 mipmaps 收集各层，普通纹理取 image 为基级
 * - TextureUtils.fullMipChainLength：完整 mip 链层数计算
 * - TextureUtils.concatMipLevelBytes：按基级→最小层顺序连续拼接
 */
package test_loaders

import std.unittest.*
import std.collection.*
import three.renderers.textures.TextureUtils
import three.renderers.textures.Texture
import three.renderers.textures.CompressedTexture
import three.utils.constants.RGB_S3TC_DXT1_Format

public class TextureMipChainTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("TextureMipChainTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_collect_compressed_levels(); () }
            suiteBuilder.add(UnitTestCase.create("test_collect_compressed_levels", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_collect_plain_texture(); () }
            suiteBuilder.add(UnitTestCase.create("test_collect_plain_texture", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_full_mip_chain_length(); () }
            suiteBuilder.add(UnitTestCase.create("test_full_mip_chain_length", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_concat_level_bytes(); () }
            suiteBuilder.add(UnitTestCase.create("test_concat_level_bytes", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func makeLevel(size: Int64, fill: UInt8): HashMap<String, Any> {
        let mip = HashMap<String, Any>()
        mip.add("data", Array<UInt8>(size, { _ => fill }))
        return mip
    }

    /// 压缩纹理：image 为空，两层 mip 均从 mipmaps 按序收集
    func test_collect_compressed_levels() {
        let tex = CompressedTexture(Array<UInt8>(), 4, 4, format: RGB_S3TC_DXT1_Format)
        tex.mipmaps.add(makeLevel(8, 1))
        tex.mipmaps.add(makeLevel(8, 2))

        let levels = TextureUtils.collectMipLevelBytes(tex)
        assertEqual("压缩纹理收集 2 层", "true", levels.size == 2, true)
        if (levels.size == 2) {
            assertEqual("第 0 层为基级", "true", levels[0].size == 8 && levels[0][0] == 1u8, true)
            assertEqual("第 1 层次级", "true", levels[1].size == 8 && levels[1][0] == 2u8, true)
        }
    }

    /// 普通纹理：image 作为基级，无手工 mip 时只有 1 层
    func test_collect_plain_texture() {
        let tex = Texture()
        tex.image = Array<UInt8>(16, { _ => 7u8 })
        let levels = TextureUtils.collectMipLevelBytes(tex)
        assertEqual("普通纹理 1 层", "true", levels.size == 1, true)
        if (levels.size == 1) {
            assertEqual("基级来自 image", "true", levels[0].size == 16 && levels[0][0] == 7u8, true)
        }
    }

    func test_full_mip_chain_length() {
        assertEqual("4x4 → 3 层", "true", TextureUtils.fullMipChainLength(4, 4) == 3, true)
        assertEqual("8x4 → 4 层", "true", TextureUtils.fullMipChainLength(8, 4) == 4, true)
        assertEqual("1x1 → 1 层", "true", TextureUtils.fullMipChainLength(1, 1) == 1, true)
        assertEqual("5x5 → 3 层", "true", TextureUtils.fullMipChainLength(5, 5) == 3, true)
        assertEqual("非法尺寸 → 1 层", "true", TextureUtils.fullMipChainLength(0, 0) == 1, true)
    }

    func test_concat_level_bytes() {
        let levels = ArrayList<Array<UInt8>>()
        levels.add(Array<UInt8>(8, { _ => 1u8 }))
        levels.add(Array<UInt8>(2, { _ => 2u8 }))
        levels.add(Array<UInt8>(1, { _ => 3u8 }))

        let merged = TextureUtils.concatMipLevelBytes(levels, 3)
        assertEqual("拼接总长度", "true", merged.size == 11, true)
        assertEqual("基级在前", "true", merged[0] == 1u8 && merged[7] == 1u8, true)
        assertEqual("次级位置正确", "true", merged[8] == 2u8 && merged[9] == 2u8, true)
        assertEqual("最小层在末尾", "true", merged[10] == 3u8, true)

        // count 超过实际层数时按实际层数处理
        let partial = TextureUtils.concatMipLevelBytes(levels, 1)
        assertEqual("只拼接基级", "true", partial.size == 8, true)
    }
}
