/**
 * @file ExtrudeGeometryTest
 * @brief test_extras: ExtrudeGeometry 单元测试（纯逻辑，不涉及渲染）
 *
 * 检测 three.renderers.geometry.ExtrudeGeometry 能力：
 * - 无洞轮廓挤出生成 position/index 属性
 * - 带洞轮廓挤出的顶点数包含孔洞点（不再丢洞）
 */
package test_extras

import std.unittest.*
import std.collection.*
import three.renderers.geometry.Shape
import three.renderers.geometry.Path
import three.renderers.geometry.ExtrudeGeometry
import three.core.math.Vector3

public class ExtrudeGeometryTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("ExtrudeGeometryTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_extrude_no_hole(); () }
            suiteBuilder.add(UnitTestCase.create("test_extrude_no_hole", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_extrude_with_hole(); () }
            suiteBuilder.add(UnitTestCase.create("test_extrude_with_hole", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_extrude_bevel(); () }
            suiteBuilder.add(UnitTestCase.create("test_extrude_bevel", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func test_extrude_no_hole() {
        let shape = Shape([
            Vector3(-1.0, -1.0, 0.0), Vector3(1.0, -1.0, 0.0), Vector3(1.0, 1.0, 0.0), Vector3(-1.0, 1.0, 0.0)
        ])
        let opts = HashMap<String, Any>()
        opts.add("depth", 2.0)
        let g = ExtrudeGeometry(shape, opts)
        assertEqual("position 属性存在", "true", g.getAttribute("position").isSome(), true)
        assertEqual("index 存在", "true", g.getIndex().isSome(), true)
        let posCount = g.getAttribute("position").getOrThrow().count
        let idxCount = g.getIndex().getOrThrow().count
        assertEqual("顶点数 > 0", "true", posCount > 0, true)
        assertEqual("索引数 > 0", "true", idxCount > 0, true)
    }

    func test_extrude_with_hole() {
        let opts = HashMap<String, Any>()
        opts.add("depth", 1.0)

        // 无洞基准（同一外形）
        let base = Shape([
            Vector3(-2.0, -2.0, 0.0), Vector3(2.0, -2.0, 0.0), Vector3(2.0, 2.0, 0.0), Vector3(-2.0, 2.0, 0.0)
        ])
        let baseG = ExtrudeGeometry(base, opts)
        let basePos = baseG.getAttribute("position").getOrThrow().count

        // 带洞：外形 + 内部孔洞
        let outer = Shape([
            Vector3(-2.0, -2.0, 0.0), Vector3(2.0, -2.0, 0.0), Vector3(2.0, 2.0, 0.0), Vector3(-2.0, 2.0, 0.0)
        ])
        let hole = Path([
            Vector3(-1.0, -1.0, 0.0), Vector3(1.0, -1.0, 0.0), Vector3(1.0, 1.0, 0.0), Vector3(-1.0, 1.0, 0.0)
        ])
        outer.holes.add(hole)
        let g = ExtrudeGeometry(outer, opts)

        assertEqual("带洞 position 存在", "true", g.getAttribute("position").isSome(), true)
        assertEqual("带洞 index 存在", "true", g.getIndex().isSome(), true)
        let withHolePos = g.getAttribute("position").getOrThrow().count
        // 孔洞点参与顶点构建：带洞顶点数应严格大于无洞基准
        assertEqual("带洞顶点数更多", "true", withHolePos > basePos, true)
    }

    /**
     * @brief 启用 bevel 后：顶点层数增多、z 范围超出 [0, depth]、索引不越界
     * @explain 覆盖 renderers-shell-completion Task 7.3（bevel 参数生效）。
     */
    func test_extrude_bevel() {
        let depth = 1.0
        // 基准：无 bevel
        let flatShape = Shape([
            Vector3(-1.0, -1.0, 0.0), Vector3(1.0, -1.0, 0.0), Vector3(1.0, 1.0, 0.0), Vector3(-1.0, 1.0, 0.0)
        ])
        let flatOpts = HashMap<String, Any>()
        flatOpts.add("depth", depth)
        let flat = ExtrudeGeometry(flatShape, flatOpts)
        let flatPos = flat.getAttribute("position").getOrThrow().count

        // 带 bevel
        let bevShape = Shape([
            Vector3(-1.0, -1.0, 0.0), Vector3(1.0, -1.0, 0.0), Vector3(1.0, 1.0, 0.0), Vector3(-1.0, 1.0, 0.0)
        ])
        let bevOpts = HashMap<String, Any>()
        bevOpts.add("depth", depth)
        bevOpts.add("bevelEnabled", true)
        bevOpts.add("bevelThickness", 0.2)
        bevOpts.add("bevelSize", 0.1)
        bevOpts.add("bevelSegments", 2)
        let g = ExtrudeGeometry(bevShape, bevOpts)
        assertEqual("bevel position 存在", "true", g.getAttribute("position").isSome(), true)
        assertEqual("bevel index 存在", "true", g.getIndex().isSome(), true)

        let posAttr = g.getAttribute("position").getOrThrow()
        let idxAttr = g.getIndex().getOrThrow()
        let posCount = posAttr.count
        let idxCount = idxAttr.count
        assertEqual("bevel 顶点数 > 0", "true", posCount > 0, true)
        assertEqual("bevel 索引数 > 0", "true", idxCount > 0, true)
        // 倒角增加多层：顶点数应严格多于无 bevel
        assertEqual("bevel 顶点数更多", "true", posCount > flatPos, true)

        // z 范围应超出 [0, depth]（底部 -bevelThickness，顶部 depth+bevelThickness）
        let arr = posAttr.array
        var zmin = arr[2]
        var zmax = arr[2]
        var k = 2
        while (k < arr.size) {
            if (arr[k] < zmin) {
                zmin = arr[k]
            }
            if (arr[k] > zmax) {
                zmax = arr[k]
            }
            k += 3
        }
        assertEqual("bevel zmin < 0", "true", zmin < -0.05, true)
        assertEqual("bevel zmax > depth", "true", zmax > depth + 0.05, true)

        // 索引越界检查
        let iarr = idxAttr.array
        var maxIdx = 0.0
        for (v in iarr) {
            if (v > maxIdx) {
                maxIdx = v
            }
        }
        assertEqual("bevel 索引未越界", "true", maxIdx < Float64(posCount), true)

        // 闭合网格有向体积：>0 表示整体外向绕序（法线朝外），可捕获绕序翻转
        var vol = 0.0
        var t = 0
        while (t + 2 < iarr.size) {
            let ia = Int64(iarr[t])
            let ib = Int64(iarr[t + 1])
            let ic = Int64(iarr[t + 2])
            let ax = arr[ia * 3]
            let ay = arr[ia * 3 + 1]
            let az = arr[ia * 3 + 2]
            let bx = arr[ib * 3]
            let by = arr[ib * 3 + 1]
            let bz = arr[ib * 3 + 2]
            let cx = arr[ic * 3]
            let cy = arr[ic * 3 + 1]
            let cz = arr[ic * 3 + 2]
            vol += ax * (by * cz - bz * cy) - ay * (bx * cz - bz * cx) + az * (bx * cy - by * cx)
            t += 3
        }
        vol /= 6.0
        assertEqual("bevel 网格外向绕序(体积>0)", "true", vol > 0.0, true)
    }
}
