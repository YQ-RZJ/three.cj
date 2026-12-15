/**
 * @file SceneBehaviorTest
 * @brief 补充迁移上游 JS 库 test/unit/src/scenes/Scene.tests.js 的 copy 断言
 *
 * 对照 JS:
 *   const scene = new Scene(); scene.background = new Color();
 *   const copy = scene.copy(scene2); copy 拷贝背景等属性
 */
package test_j_scenes

import std.unittest.*
import three.scene.scenegraph.*
import three.core.math.Color
import three.renderers.textures.*

public class SceneBehaviorTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("SceneBehaviorTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_copy(); () }
            suiteBuilder.add(UnitTestCase.create("test_copy", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_background_texture_and_cube(); () }
            suiteBuilder.add(UnitTestCase.create("test_background_texture_and_cube", configuration: caseConfig,
                body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_copy() {
        // 对照 JS: scene.copy(source) 拷贝 background 属性
        let src = Scene()
        src.background = Some(Color(0x335577))
        let dst = Scene()
        dst.copy(src, true)
        match (dst.background) {
            case Some(c) => match (c) {
                case col: Color => assertEqual("copy background", "true", (col.getHex() == 0x335577u32).toString(), "true")
                case _ => assertEqual("copy background", "true", "false", "true")
            }
            case None => assertEqual("copy background", "true", "false", "true")
        }
    }

    /**
     * @brief 场景背景支持 Texture / CubeTexture（IBackground），且 copy 保留纹理背景
     * @explain 覆盖 renderers-shell-completion Task 3 的类型接线：scene.background 接受
     * Texture（含 CubeTexture 子类），Scene.copy 对纹理背景走 clone 分支。
     */
    func test_background_texture_and_cube() {
        // Texture 背景赋值
        let scene = Scene()
        scene.background = Some(Texture(width: 4, height: 4))
        let texOk = match (scene.background) {
            case Some(b) => match (b) {
                case _: Texture => true
                case _ => false
            }
            case None => false
        }
        assertEqual("background 接受 Texture", "true", texOk.toString(), "true")

        // CubeTexture 背景赋值（CubeTexture <: Texture <: IBackground）
        scene.background = Some(CubeTexture())
        let cubeOk = match (scene.background) {
            case Some(b) => match (b) {
                case _: CubeTexture => true
                case _ => false
            }
            case None => false
        }
        assertEqual("background 接受 CubeTexture", "true", cubeOk.toString(), "true")

        // copy 保留纹理背景（Scene.copy 走 case t: Texture => clone）
        let src = Scene()
        src.background = Some(Texture(width: 2, height: 2))
        let dst = Scene()
        dst.copy(src, true)
        let copyOk = match (dst.background) {
            case Some(b) => match (b) {
                case _: Texture => true
                case _ => false
            }
            case None => false
        }
        assertEqual("copy 保留 Texture 背景", "true", copyOk.toString(), "true")
    }
}
