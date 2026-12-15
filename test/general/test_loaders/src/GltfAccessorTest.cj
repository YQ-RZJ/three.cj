/**
 * @file GltfAccessorTest
 * @brief test_loaders: GltfLoader accessor 语义与未支持扩展（纯逻辑，不涉及渲染）
 *
 * 覆盖项：
 * - accessor.normalized：UNSIGNED_BYTE 属性归一化到 [0,1]（COLOR_0）
 * - JOINTS_0 保持整数语义，不归一化
 * - accessor.sparse 显式抛错
 * - KHR_draco_mesh_compression（extensionsRequired）→ load 走 onError
 */
package test_loaders

import std.unittest.*
import std.collection.*
import std.math.*
import std.fs.*
import three.resource.loader.GltfLoader
import three.resource.loader.LoadingManager
import three.scene.entity.Mesh
import three.scene.objects.Object3D
import three.scene.scenegraph.Group
import three.renderers.buffer.BufferAttribute

class GltfLoadState {
    public var loads: Int64 = 0
    public var errors: Int64 = 0
    public var managerLoads: Int64 = 0
}

public class GltfAccessorTest <: TestClass {
    public override func asTestSuite(): TestSuite {
        let suiteBuilder = TestSuite.builder("GltfAccessorTest")

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_normalized_and_joints(); () }
            suiteBuilder.add(UnitTestCase.create("test_normalized_and_joints", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_sparse_accessor_throws(); () }
            suiteBuilder.add(UnitTestCase.create("test_sparse_accessor_throws", configuration: caseConfig, body: testFunc))
        }()

        { =>
            let caseConfig = Configuration()
            let testFunc = { => test_draco_extension_reports_error(); () }
            suiteBuilder.add(UnitTestCase.create("test_draco_extension_reports_error", configuration: caseConfig, body: testFunc))
        }()

        return suiteBuilder.build()
    }

    func m1(k: String, v: Any): HashMap<String, Any> {
        let m = HashMap<String, Any>()
        m.add(k, v)
        return m
    }

    /// 24 字节：前 12 字节为 COLOR_0（UBYTE VEC4），后 12 字节为 JOINTS_0（UBYTE VEC4）
    func buildBuffer(): Array<UInt8> {
        let color: Array<UInt8> = [0, 128, 255, 255, 255, 0, 0, 255, 10, 20, 30, 40]
        let joints: Array<UInt8> = [0, 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11]
        let out = ArrayList<UInt8>()
        for (b in color) { out.add(b) }
        for (b in joints) { out.add(b) }
        return out.toArray()
    }

    func accessor(byteOffset: Int64, normalized: Bool): HashMap<String, Any> {
        let m = HashMap<String, Any>()
        m.add("bufferView", Int64(0))
        m.add("byteOffset", byteOffset)
        m.add("componentType", Int64(5121))  // UNSIGNED_BYTE
        m.add("count", Int64(3))
        m.add("type", "VEC4")
        if (normalized) { m.add("normalized", true) }
        return m
    }

    func buildJson(accessors: Array<Any>): HashMap<String, Any> {
        let json = HashMap<String, Any>()
        let buffers: Array<Any> = [m1("byteLength", Int64(24))]
        json.add("buffers", buffers)
        let bv = HashMap<String, Any>()
        bv.add("buffer", Int64(0))
        bv.add("byteOffset", Int64(0))
        bv.add("byteLength", Int64(24))
        let bufferViews: Array<Any> = [bv]
        json.add("bufferViews", bufferViews)
        json.add("accessors", accessors)

        let attrs = HashMap<String, Any>()
        attrs.add("COLOR_0", Int64(0))
        attrs.add("JOINTS_0", Int64(1))
        let prim = HashMap<String, Any>()
        prim.add("attributes", attrs)
        let primitives: Array<Any> = [prim]
        let meshDef = HashMap<String, Any>()
        meshDef.add("primitives", primitives)
        let meshes: Array<Any> = [meshDef]
        json.add("meshes", meshes)
        return json
    }

    func findMesh(group: Group): Option<Mesh> {
        for (child in group.children) {
            if (let Some(mesh) <- (child as Mesh)) { return Some(mesh) }
        }
        return None
    }

    func test_normalized_and_joints() {
        let loader = GltfLoader()
        let accessors: Array<Any> = [accessor(0, true), accessor(12, false)]
        let json = buildJson(accessors)
        let group = loader.parse(json, buildBuffer(), ".")
        let meshOpt = findMesh(group)
        assertEqual("解析出 Mesh", "true", meshOpt.isSome(), true)
        match (meshOpt) {
            case Some(mesh) =>
                // COLOR_0 normalized：128/255 ≈ 0.50196，255 → 1.0
                match (mesh.geometry.getAttribute("color")) {
                    case Some(attr) =>
                        assertEqual("COLOR_0 归一化 0", "true", abs(attr.array[0]) < 1e-9, true)
                        assertEqual("COLOR_0 归一化 128", "true", abs(attr.array[1] - 128.0 / 255.0) < 1e-9, true)
                        assertEqual("COLOR_0 归一化 255", "true", abs(attr.array[2] - 1.0) < 1e-9, true)
                    case None => assertEqual("color 属性", "true", false, true)
                }
                // JOINTS_0 非 normalized：保持原始整数
                match (mesh.geometry.getAttribute("skinIndex")) {
                    case Some(attr) =>
                        assertEqual("JOINTS_0 索引保留整数", "true", attr.array[1] == 1.0 && attr.array[4] == 4.0, true)
                        assertEqual("JOINTS_0 未归一化", "true", attr.array[11] == 11.0, true)
                    case None => assertEqual("skinIndex 属性", "true", false, true)
                }
            case None => ()
        }
    }

    func test_sparse_accessor_throws() {
        let loader = GltfLoader()
        let sparseAccessor = accessor(0, false)
        // 最小 sparse 定义（本实现不支持，应显式抛错而不是读出 0）
        let sparse = HashMap<String, Any>()
        sparse.add("count", Int64(1))
        sparseAccessor.add("sparse", sparse)
        let accessors: Array<Any> = [sparseAccessor, accessor(12, false)]
        let json = buildJson(accessors)
        var threw = false
        try {
            let _group = loader.parse(json, buildBuffer(), ".")
        } catch (_: Exception) {
            threw = true
        }
        assertEqual("sparse accessor 显式抛错", "true", threw, true)
    }

    func test_draco_extension_reports_error() {
        let path = "test_draco_model.gltf"
        let jsonText = #"""
{"asset":{"version":"2.0"},"extensionsRequired":["KHR_draco_mesh_compression"]}
"""#
        File.writeTo(path, jsonText.toArray())
        let state = GltfLoadState()
        let mgr = LoadingManager(onLoad: Some({ => state.managerLoads += 1 }))
        let loader = GltfLoader(mgr)
        loader.load(path, { _ => state.loads += 1 }, { _ => () }, { _ => state.errors += 1 })

        assertEqual("Draco 扩展 onError", "true", state.errors == 1, true)
        assertEqual("未回调 onLoad", "true", state.loads == 0, true)
        assertEqual("manager 计数闭合", "true", state.managerLoads == 1, true)
        let _removed = removeIfExists(path)
    }
}
