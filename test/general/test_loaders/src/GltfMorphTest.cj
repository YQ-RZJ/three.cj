/**
 * @file GltfMorphTest
 * @brief test_loaders: GltfLoader 形变目标（morph target）解析单元测试（纯逻辑，不涉及渲染）
 *
 * 覆盖项：
 * - primitives[].targets 的 POSITION 偏移解析到 geometry.morphAttributes；
 * - geometry.morphTargetsRelative 为 true（glTF target 为相对偏移）；
 * - mesh.weights 解析到 Mesh.morphTargetInfluences；
 * - mesh.extras.targetNames 解析到 Mesh.morphTargetDictionary。
 */
package test_loaders

import std.unittest.*
import std.collection.*
import std.math.*
import three.resource.loader.GltfLoader
import three.scene.entity.Mesh
import three.scene.objects.Object3D

public class GltfMorphTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("GltfMorphTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_parse_morph_targets(); () }
            suiteBuilder.add(UnitTestCase.create("test_parse_morph_targets", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func m1(k: String, v: Any): HashMap<String, Any> {
        let m = HashMap<String, Any>()
        m.add(k, v)
        return m
    }

    func accessor(byteOffset: Int64, count: Int64, typeStr: String): HashMap<String, Any> {
        let m = HashMap<String, Any>()
        m.add("bufferView", Int64(0))
        m.add("byteOffset", byteOffset)
        m.add("componentType", Int64(5126))
        m.add("count", count)
        m.add("type", typeStr)
        return m
    }

    func bufferView(byteLength: Int64): HashMap<String, Any> {
        let m = HashMap<String, Any>()
        m.add("buffer", Int64(0))
        m.add("byteOffset", Int64(0))
        m.add("byteLength", byteLength)
        return m
    }

    func pushF32(out: ArrayList<UInt8>, v: Float32): Unit {
        let bits = v.toBits()
        out.add(UInt8(bits & 0xFFu32))
        out.add(UInt8((bits >> 8) & 0xFFu32))
        out.add(UInt8((bits >> 16) & 0xFFu32))
        out.add(UInt8((bits >> 24) & 0xFFu32))
    }

    // 72 字节：前 36 字节为基形 3 个 VEC3 顶点，后 36 字节为 3 个 VEC3 偏移
    func buildBuffer(): Array<UInt8> {
        let out = ArrayList<UInt8>()
        let base: Array<Float32> = [0.0, 0.0, 0.0, 1.0, 0.0, 0.0, 0.0, 1.0, 0.0]
        let delta: Array<Float32> = [0.5, 0.0, 0.0, 0.5, 0.0, 0.0, 0.5, 0.0, 0.0]
        for (v in base) { pushF32(out, v) }
        for (v in delta) { pushF32(out, v) }
        return out.toArray()
    }

    func buildJson(): HashMap<String, Any> {
        let json = HashMap<String, Any>()
        let buffers: Array<Any> = [m1("byteLength", Int64(72))]
        let bufferViews: Array<Any> = [bufferView(72)]
        let accessors: Array<Any> = [
            accessor(0, 3, "VEC3"),
            accessor(36, 3, "VEC3")
        ]
        json.add("buffers", buffers)
        json.add("bufferViews", bufferViews)
        json.add("accessors", accessors)

        let prim = HashMap<String, Any>()
        prim.add("attributes", m1("POSITION", Int64(0)))
        let targets: Array<Any> = [m1("POSITION", Int64(1))]
        prim.add("targets", targets)

        let meshDef = HashMap<String, Any>()
        let primitives: Array<Any> = [prim]
        let weights: Array<Any> = [Float64(0.25)]
        let targetNames: Array<Any> = ["smile"]
        meshDef.add("primitives", primitives)
        meshDef.add("weights", weights)
        meshDef.add("extras", m1("targetNames", targetNames))
        let meshes: Array<Any> = [meshDef]
        json.add("meshes", meshes)

        let nodes: Array<Any> = [m1("mesh", Int64(0))]
        let rootNodes: Array<Any> = [Int64(0)]
        let scenes: Array<Any> = [m1("nodes", rootNodes)]
        json.add("nodes", nodes)
        json.add("scenes", scenes)
        return json
    }

    func findMesh(group: Object3D): Option<Mesh> {
        for (child in group.children) {
            if (let Some(mesh) <- (child as Mesh)) {
                return Some(mesh)
            }
            for (sub in child.children) {
                if (let Some(mesh) <- (sub as Mesh)) {
                    return Some(mesh)
                }
            }
        }
        return None
    }

    func test_parse_morph_targets() {
        let loader = GltfLoader()
        let group = loader.parse(buildJson(), buildBuffer(), ".")
        match (findMesh(group)) {
            case Some(mesh) =>
                let geom = mesh.geometry
                assertEqual("morphTargetsRelative", "true", geom.morphTargetsRelative, true)
                let posTargets = geom.morphAttributes.get("position")
                assertEqual("morph position 存在", "true", posTargets.isSome(), true)
                if (let Some(list) <- posTargets) {
                    assertEqual("morph target 数量", "1", list.size, 1)
                    if (list.size > 0) {
                        assertEqual("morph itemSize", "3", list[0].itemSize, 3)
                        assertEqual("morph count", "3", list[0].count, 3)
                        assertEqual("morph delta x", "true", abs(list[0].array[0] - 0.5) < 1e-6, true)
                    }
                }
                assertEqual("influences 数量", "1", mesh.morphTargetInfluences.size, 1)
                assertEqual("influence 值", "true", abs(mesh.morphTargetInfluences[0] - 0.25) < 1e-6, true)
                assertEqual("targetNames 字典", "true", mesh.morphTargetDictionary.contains("smile"), true)
            case None =>
                assertEqual("找到 mesh", "true", false, true)
        }
    }
}
