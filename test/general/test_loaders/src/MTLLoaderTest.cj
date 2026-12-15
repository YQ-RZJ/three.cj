/**
 * @file MTLLoaderTest
 * @brief test_loaders: MTLLoader 单元测试（纯逻辑，不涉及渲染）
 *
 * 检测 three.loaders.MTLLoader / MaterialCreator 能力（对照 JS MTLLoader.parse）：
 * - newmtl 材质声明
 * - Kd/Ks/Ns/d 材质属性解析
 * - illum 映射（0→Basic、2+Ke→Standard）与 userData["illum"]
 * - map_Kd 贴图加载与缺失贴图保留材质
 */
package test_loaders

import std.unittest.*
import std.collection.*
import std.math.*
import three.resource.loader.MTLLoader
import three.resource.loader.MaterialCreator
import three.renderers.materials.MeshPhongMaterial
import three.renderers.materials.MeshStandardMaterial
import three.renderers.materials.MeshBasicMaterial

public class MTLLoaderTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("MTLLoaderTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_parse_material(); () }
            suiteBuilder.add(UnitTestCase.create("test_parse_material", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_illum_and_emissive(); () }
            suiteBuilder.add(UnitTestCase.create("test_illum_and_emissive", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_illum_zero_uses_basic(); () }
            suiteBuilder.add(UnitTestCase.create("test_illum_zero_uses_basic", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_map_kd_texture(); () }
            suiteBuilder.add(UnitTestCase.create("test_map_kd_texture", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_map_kd_missing_keeps_material(); () }
            suiteBuilder.add(UnitTestCase.create("test_map_kd_missing_keeps_material", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_parse_material() {
        // 对照 JS: MTLLoader.parse(text) → MaterialCreator
        let loader = MTLLoader()
        let mtlText = #"""
newmtl material_1
Ka 0.1 0.1 0.1
Kd 1.0 0.5 0.0
Ks 0.5 0.5 0.5
Ns 100.0
d 0.5
"""#
        let creator = loader.parse(mtlText, "")
        assertEqual("返回 MaterialCreator", "true", creator is MaterialCreator, true)
        // 对照 JS: creator.create(name) 创建材质
        let material = creator.create("material_1")
        assertEqual("材质创建成功", "true", material.isSome(), true)
        match (material) {
            case Some(m) =>
                match (m) {
                    case p: MeshPhongMaterial =>
                        // Kd → color（1.0, 0.5, 0.0）
                        assertEqual("Kd color 应用", "true", p.color.r == 1.0 && p.color.g == 0.5 && p.color.b == 0.0, true)
                        // Ks → specular
                        assertEqual("Ks specular 应用", "true", p.specular.r == 0.5, true)
                        // Ns → shininess
                        assertEqual("Ns shininess 应用", "true", p.shininess == 100.0, true)
                        // d → opacity / transparent
                        assertEqual("d opacity 应用", "true", abs(p.opacity - 0.5) < 1e-9, true)
                        assertEqual("d transparent 应用", "true", p.transparent, true)
                    case _ => assertEqual("MeshPhongMaterial", "true", false, true)
                }
            case None => ()
        }
        // 未声明的材质名返回 None
        assertEqual("未知材质返回 None", "true", creator.create("unknown").isNone(), true)
    }

    /// illum 2 + Ke：Phong 无 emissive 字段 → 升级 MeshStandardMaterial 并应用 Ke
    func test_illum_and_emissive() {
        let loader = MTLLoader()
        let mtlText = #"""
newmtl lit
Kd 0.2 0.4 0.6
Ke 1.0 0.5 0.0
Ns 50.0
illum 2
"""#
        let creator = loader.parse(mtlText, "")
        match (creator.create("lit")) {
            case Some(m) =>
                match (m) {
                    case s: MeshStandardMaterial =>
                        assertEqual("Kd → color", "true", abs(s.color.r - 0.2) < 1e-9 && abs(s.color.b - 0.6) < 1e-9, true)
                        assertEqual("Ke → emissive", "true", s.emissive.r == 1.0 && s.emissive.g == 0.5 && s.emissive.b == 0.0, true)
                        assertEqual("Ns → roughness 换算", "true", abs(s.roughness - sqrt(2.0 / 52.0)) < 1e-9, true)
                        assertEqual("illum 记录到 userData", "true", s.userData.contains("illum"), true)
                    case _ => assertEqual("MeshStandardMaterial", "true", false, true)
                }
            case None => assertEqual("材质创建成功", "true", false, true)
        }
    }

    /// illum 0 → MeshBasicMaterial（无光照模型）
    func test_illum_zero_uses_basic() {
        let loader = MTLLoader()
        let mtlText = #"""
newmtl unlit
Kd 1.0 0.0 0.0
illum 0
"""#
        let creator = loader.parse(mtlText, "")
        match (creator.create("unlit")) {
            case Some(m) =>
                match (m) {
                    case b: MeshBasicMaterial =>
                        assertEqual("illum 0 → Basic color", "true", b.color.r == 1.0 && b.color.g == 0.0, true)
                    case _ => assertEqual("MeshBasicMaterial", "true", false, true)
                }
            case None => assertEqual("材质创建成功", "true", false, true)
        }
    }

    /// map_Kd 生效：材质 map 指向加载后的纹理（基于 baseUrl 解析）
    func test_map_kd_texture() {
        let loader = MTLLoader()
        let mtlText = #"""
newmtl tex
Kd 1.0 1.0 1.0
map_Kd checker.png
"""#
        // baseUrl = "res/"（TextureLoader 的 path 直接拼接 URL，需带尾部分隔符）
        let creator = loader.parse(mtlText, "res/")
        match (creator.create("tex")) {
            case Some(m) =>
                match (m) {
                    case s: MeshStandardMaterial =>
                        assertEqual("map_Kd → map 已加载", "true", s.map.isSome(), true)
                        match (s.map) {
                            case Some(t) =>
                                assertEqual("纹理尺寸有效", "true", t.width > 0 && t.height > 0, true)
                            case None => ()
                        }
                    case _ => assertEqual("带贴图材质升级 Standard", "true", false, true)
                }
            case None => assertEqual("材质创建成功", "true", false, true)
        }
    }

    /// 缺失贴图：材质仍创建，map 为空，错误走日志
    func test_map_kd_missing_keeps_material() {
        let loader = MTLLoader()
        let mtlText = #"""
newmtl tex_missing
Kd 0.5 0.5 0.5
map_Kd not_exists_9527.png
"""#
        let creator = loader.parse(mtlText, "res/")
        match (creator.create("tex_missing")) {
            case Some(m) =>
                match (m) {
                    case s: MeshStandardMaterial =>
                        assertEqual("材质仍创建", "true", s.kind == "MeshStandardMaterial", true)
                        assertEqual("贴图缺失 map 为空", "true", s.map.isNone(), true)
                    case _ => assertEqual("材质类型", "true", false, true)
                }
            case None => assertEqual("材质仍创建", "true", false, true)
        }
    }
}
