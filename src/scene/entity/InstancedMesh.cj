/**
 * @LICENSE
 * Copyright 2026 RaoZiJun
 *
 * Licensed under the Apache License, Version 2.0 (the "License");
 * you may not use this file except in compliance with the License.
 * You may obtain a copy of the License at
 *
 *    http://www.apache.org/licenses/LICENSE-2.0
 *
 * Unless required by applicable law or agreed to in writing, software
 * distributed under the License is distributed on an "AS IS" BASIS,
 * WITHOUT WARRANTIES OR CONDITIONS OF ANY KIND, either express or implied.
 * See the License for the specific language governing permissions and
 * limitations under the License.
 *
 * Runtime Library Exception to the Apache 2.0 License:
 *
 * As an exception, if you use this Software to compile your source code and
 * portions of this Software are embedded into the binary product as a result,
 * you may redistribute such product without providing attribution as would
 * otherwise be required by Sections 4(a), 4(b) and 4(d) of the License.
 *
 * @file[zh-cn] InstancedMesh 实例化网格
 * @brief[zh-cn] 将同一几何/材质渲染 count 次的渲染对象，每次带独立变换矩阵/颜色
 * @explain[zh-cn] 用于森林（树）、草地（草）、粒子群等大量重复几何；远比逐个 Mesh 高效。
 * 各实例的位置/旋转/缩放由 instanceMatrix（每实例 16 个 Float64）控制；
 * instanceColor 可选，控制每实例颜色；morphTexture 控制 morph target 的实例化。
 * 继承 Mesh；raycast 处理每实例独立变换后的几何相交。
 *
 * @file[en] InstancedMesh  Instanced mesh
 * @brief[en] Renders the same geometry/material count times, each with independent transform matrix/color
 * @explain[en] Used for forests (trees), grass, particle swarms and other large-scale repeated geometry; far more efficient than individual Meshes.
 * Each instance's position/rotation/scale is controlled by instanceMatrix (16 Float64 per instance);
 * instanceColor is optional, controlling per-instance color; morphTexture controls morph target instancing.
 * Inherits Mesh; raycast handles per-instance independent transform geometry intersection.
 */
package three.scene.entity

import three._vendor.fastjson.*
import three._vendor.fastjson.macros.*
import three._vendor.fastjson.stream.*
import three.renderers.buffer.*
import three.renderers.geometry.*
import three.scene.objects.*
import three.core.time.*
import three.renderers.rendertarget.*
import three.core.event.*
import three.core.math.*
import three.renderers.materials.*
import three.renderers.cameras.*
import three.utils.constants.*
import three.renderers.textures.DataTexture
import three.utils.memory.AutoFreePtr
import std.collection.*
import std.math.*
import three.utils.safe.IReleasable

/**
 * @brief[zh-cn] 实例化网格，将同一几何/材质渲染多次，每次带独立变换矩阵/颜色
 *
 * @brief[en] Instanced mesh that renders the same geometry/material multiple times with independent transform/color
 */
@JsonAdapter[polymorphic = true ; ignorePrivate = true ; withSuperClass = Mesh]
public open class InstancedMesh <: Mesh & IReleasable {

    /**
     * @brief[zh-cn] 实例变换矩阵缓冲（每实例 16 个 Float64，column-major）
     *
     * @brief[en] Instance transform matrix buffer (16 Float64 per instance, column-major)
     */
    public var instanceMatrix: InstancedBufferAttribute

    // 实例颜色缓冲（可选，None 表示无独立颜色，用材质颜色）。
    @JsonIgnore
    public var instanceColor: Option<InstancedBufferAttribute>

    // morph target 贴图（可选，用于实例化 morph target 的纹理存储）。
    
    @JsonIgnore
    public var morphTexture: Option<DataTexture>

    // 包围盒（可选，computeBoundingBox 后填充）。
    @JsonIgnore
    public var boundingBox: Option<Box3>

    // 包围球（可选，computeBoundingSphere 后填充）。
    @JsonIgnore
    public var boundingSphere: Option<Sphere>

    // 构造一个新的实例化网格。
    // geometry - 顶点/索引几何。
    // material - 材质。
    // count - 实例数量。
    public init(geometry!: BufferGeometry = BufferGeometry(), material!: Material = Material(), count!: Int64 = 0) {
        super(geometry: geometry, material: material)
        this.count = count
        this.instanceMatrix = InstancedBufferAttribute(Array<Float64>(count * 16, { _ => 0.0 }), 16)
        this.instanceColor = None
        this.morphTexture = None
        this.boundingBox = None
        this.boundingSphere = None
        // 直接写入单位矩阵：open class 的构造器内不能调用可被覆写的实例方法，
        // 故不调用 setMatrixAt，改为就地写 instanceMatrix。
        // Write identity matrices directly: an open class constructor cannot call overridable
        // instance methods, so write into instanceMatrix in place instead of calling setMatrixAt.
        for (i in 0..count) { Matrix4().toArray(this.instanceMatrix.array, offset: i * 16) }
    }

    // 设置指定实例的变换矩阵。
    // index - 实例索引。
    // matrix - 变换矩阵。
    public func setMatrixAt(index: Int64, matrix: Matrix4): Unit {
        matrix.toArray(this.instanceMatrix.array, offset: index * 16)
    }

    // 取指定实例的变换矩阵到目标矩阵。
    // index - 实例索引。
    // matrix - 接收结果的目标矩阵。
    public func getMatrixAt(index: Int64, matrix: Matrix4): Matrix4 {
        return matrix.fromArray(this.instanceMatrix.array, offset: index * 16)
    }

    // 设置指定实例的颜色。
    // index - 实例索引。
    // color - 颜色。
    public func setColorAt(index: Int64, color: Color): Unit {
        if (let Some(ic) <- this.instanceColor) {
            color.toArray(ic.array, offset: index * 3)
        } else {
            let ic = InstancedBufferAttribute(Array<Float64>(this.instanceMatrix.count * 3, { _ => 1.0 }), 3)
            color.toArray(ic.array, offset: index * 3)
            this.instanceColor = Some(ic)
        }
    }

    // 取指定实例的颜色到目标颜色。
    // index - 实例索引。
    // color - 接收结果的目标颜色。
    public func getColorAt(index: Int64, color: Color): Color {
        if (let Some(ic) <- this.instanceColor) {
            return color.fromArray(ic.array, offset: index * 3)
        } else {
            return color.set(1.0, 1.0, 1.0)
        }
    }

    // 计算包围盒。遍历所有实例变换矩阵，取每实例 translation（elements[12..14]）
    // expand 到 boundingBox；几何本身包围盒由 Mesh.computeBoundingBox 处理（此处仅实例位置）。
    public func computeBoundingBox(): Unit {
        if (let Some(box) <- this.boundingBox) {
            box.makeEmpty()
        } else {
            this.boundingBox = Some(Box3())
        }
        if (let Some(box) <- this.boundingBox) {
            for (i in 0..this.count) {
                let m = Matrix4()
                this.getMatrixAt(i, m)
                box.expandByPoint(Vector3(m.elements[12], m.elements[13], m.elements[14]))
            }
        }
    }

    // 计算包围球。先 computeBoundingBox，再用 box.getBoundingSphere 填充。
    public func computeBoundingSphere(): Unit {
        if (let Some(sphere) <- this.boundingSphere) {
            sphere.makeEmpty()
        } else {
            this.boundingSphere = Some(Sphere())
        }
        this.computeBoundingBox()
        // 仓颉 match 不支持元组双值块，故用嵌套 match 同时解包 (box, sphere)。
        if (let Some(box) <- this.boundingBox && let Some(sphere) <- this.boundingSphere) {
            box.getBoundingSphere(sphere)
        }
    }

    /**
     * @brief[zh-cn] 世界空间包围球（视锥剔除用，覆写基类实现）
     * @explain[zh-cn] 基类实现只变换基础几何包围球，不含实例分布——实例散布在世界各处时
     * 剔除会误删可见实例。此处取"实例平移并集球（经 matrixWorld 变换）+ 基础几何半径 ×
     * 最大实例缩放"，结果保守覆盖全部实例。O(count) 扫描 instanceMatrix，无逐实例矩阵求逆。
     *
     * @brief[en] World bounding sphere for frustum culling (overrides base implementation)
     * @explain[en] The base implementation only transforms the base geometry sphere and ignores
     * instance distribution — culling would wrongly drop visible instances. This override unions
     * per-instance translations (transformed by matrixWorld) and adds geometry radius scaled by
     * the max instance scale, conservatively covering all instances. O(count) scan of
     * instanceMatrix without per-instance matrix inversion.
     */
    public override func getWorldBoundingSphere(): Option<Array<Float64>> {
        if (this.count <= 0) { return super.getWorldBoundingSphere() }
        // 基础几何包围球半径（平移并集球不含几何体自身延展）
        this.geometry.computeBoundingSphere()
        let geomRadius = if (let Some(gs) <- this.geometry.getBoundingSphere()) {
            gs.radius
        } else {
            return super.getWorldBoundingSphere()
        }
        // 实例平移并集球（局部空间，缓存于 this.boundingSphere）
        if (let Some(_) <- this.boundingSphere) {
            ()
        } else {
            this.computeBoundingSphere()
        }
        if (let Some(bs) <- this.boundingSphere) {
            // 最大实例缩放（近似：实例矩阵三列范数最大值），用于放大几何半径
            var maxScale = 0.0
            let arr = this.instanceMatrix.array
            var i = 0
            while (i < this.count) {
                let base = i * 16
                let sx = Vector3(arr[base], arr[base + 1], arr[base + 2]).length()
                let sy = Vector3(arr[base + 4], arr[base + 5], arr[base + 6]).length()
                let sz = Vector3(arr[base + 8], arr[base + 9], arr[base + 10]).length()
                let s = max(max(sx, sy), sz)
                if (s > maxScale) { maxScale = s }
                i += 1
            }
            let sphere = Sphere().copy(bs).applyMatrix4(this.matrixWorld)
            sphere.radius += geomRadius * maxScale
            return Some([sphere.center.x, sphere.center.y, sphere.center.z, sphere.radius])
        } else {
            return super.getWorldBoundingSphere()
        }
    }

    // 设置指定实例的 morph target 形态。将 morph influences 数组写入 morphTexture。
    
    //           morphBaseInfluence = morphTargetsRelative ? 1 : 1 - morphInfluencesSum，写入 dataIndex 起首位，
    //           其后接 objectInfluences 全量。
    // 仓颉侧 DataTexture 接受 Array<UInt8>，故将 Float64 视图转 IEEE754 字节（同 Skeleton.computeBoneTexture 模式）。
    // index - 实例索引。
    // influences - morph target 影响系数数组（即 object.morphTargetInfluences）。
    public func setMorphAt(index: Int64, influences: Array<Float64>): Unit {
        let objectInfluences = influences
        let len = Int64(objectInfluences.size) + 1 // morphBaseInfluence + all influences

        
        if (let Some(_) <- this.morphTexture) {
            ()
        } else {
            // 首次惰性创建：len * count 像素，每像素 1 float（RedFormat 单通道 + FloatType）
            // 仓颉侧 DataTexture(data: Array<UInt8>, width, height, format, type)
            let totalFloats = len * this.count
            let bytes = Array<UInt8>(totalFloats * 4, { _ => 0u8 })
            this.morphTexture = Some(DataTexture(bytes, len, this.count, format: RedFormat, `type`: FloatType))
        }

        
        var morphInfluencesSum = 0.0
        for (i in 0..objectInfluences.size) {
            morphInfluencesSum += objectInfluences[i]
        }
        let morphBaseInfluence = if (this.geometry.morphTargetsRelative) { 1.0 } else { 1.0 - morphInfluencesSum }

        
        // 仓颉侧 morphTexture.source.data 是 Array<UInt8>，按 IEEE754 little-endian 逐 float 写 4 字节
        if (let Some(tex) <- this.morphTexture) {
            let data = tex.source.data
            let dataIndex = len * index
            // 写 morphBaseInfluence 到 dataIndex 位
            let baseBytes = float64ToFloat32Bytes(morphBaseInfluence)
            let baseOffset = dataIndex * 4
            for (k in 0..4) { data[baseOffset + k] = baseBytes[k] }
            // 写 objectInfluences 到 dataIndex + 1 起续位
            for (i in 0..objectInfluences.size) {
                let infBytes = float64ToFloat32Bytes(objectInfluences[i])
                let infOffset = (dataIndex + 1 + Int64(i)) * 4
                for (k in 0..4) { data[infOffset + k] = infBytes[k] }
            }
            tex.source.needsUpdate = true
        }
    }

    // 取指定实例的 morph target 形态到目标数组。从 morphTexture 读回 influences。
    
    // 仓颉侧 morphTexture.source.data 是 IEEE754 字节视图，逐 4 字节 reinterpret 回 Float32→Float64。
    // index - 实例索引。
    // influences - 接收结果的目标数组（长度需 ≥ objectInfluences.length，本实现按目标数组长度读回）。
    public func getMorphAt(index: Int64, influences: Array<Float64>): Array<Float64> {
        if (let Some(tex) <- this.morphTexture) {
            let data = tex.source.data
            let len = Int64(influences.size) + 1
            let dataIndex = len * index + 1 // Skip the baseInfluenceSum at the beginning
            for (i in 0..influences.size) {
                // 4 字节 IEEE754 little-endian → Float32 → Float64
                let offset = (dataIndex + Int64(i)) * 4
                let bits = UInt32(data[offset]) | (UInt32(data[offset + 1]) << 8) | (UInt32(data[offset + 2]) << 16) | (UInt32(data[offset + 3]) << 24)
                influences[i] = float32BitsToFloat64(bits)
            }
        }
        return influences
    }

    // 更新 morph target 字典与影响系数。与 Mesh.updateMorphTargets 一致，
    // 但 morph target 数据存储在 morphTexture 中（每实例独立）。
    
    public override func updateMorphTargets(): Unit {
        // 空实现。morphTexture 在 setMorphAt 首次调用时惰性创建，无需此处预建。
    }

    // 射线相交检测。逐实例应用其变换矩阵后与 Mesh.raycast 类似处理。
    
    // raycaster - 射线发射器。
    // intersects - 命中结果累加数组。
    public override func raycast(raycaster: Raycaster, intersects: ArrayList<Intersection>): Unit {
        let matrixWorld = this.matrixWorld
        let raycastTimes = this.count

        
        // 仓颉侧实例化临时 Mesh 复用 Mesh.raycast（避免重复实现 triangle intersect）
        let mesh = Mesh(geometry: this.geometry, material: this.material)
        mesh.geometry = this.geometry
        mesh.material = this.material
        

        // test with bounding sphere first
        
        if (let Some(_) <- this.boundingSphere) {
            ()
        } else {
            this.computeBoundingSphere()
        }
        let sphere = Sphere()
        if (let Some(bs) <- this.boundingSphere) {
            sphere.copy(bs)
            sphere.applyMatrix4(matrixWorld)
            if (raycaster.ray.intersectsSphere(sphere) == false) { return }
        } else {
            return
        }

        // now test each instance
        let instanceLocalMatrix = Matrix4()
        let instanceWorldMatrix = Matrix4()
        let instanceIntersects = ArrayList<Intersection>()
        for (instanceId in 0..raycastTimes) {
            // calculate the world matrix for each instance
            this.getMatrixAt(instanceId, instanceLocalMatrix)
            instanceWorldMatrix.multiplyMatrices(matrixWorld, instanceLocalMatrix)
            // the mesh represents this single instance
            mesh.matrixWorld = instanceWorldMatrix
            instanceIntersects.clear()
            mesh.raycast(raycaster, instanceIntersects)
            // process the result of raycast
            for (i in 0..instanceIntersects.size) {
                let intersect = instanceIntersects[i]
                intersect.instanceId = instanceId
                intersect.obj = Some(this)
                intersects.add(intersect)
            }
        }
    }

    // 将给定实例化网格实例的值复制到本实例。
    public override func copy(source: Object3D, recursive: Bool): Object3D {
        super.copy(source, recursive)
        match (source) {
            case s: InstancedMesh =>
                this.instanceMatrix.copy(s.instanceMatrix)
                this.instanceColor = s.instanceColor
                this.count = s.count
            case _ => ()
        }
        return this
    }

    // 返回一个与本实例值相同的新实例化网格实例。
    public override func clone(): Object3D {
        let obj = InstancedMesh()
        return obj.copy(this, true)
    }

    /**
     * @brief[zh-cn] 释放本实例分配的 GPU 相关资源。
     *
     * @brief[en] frees GPU-related resources allocated by this instance.
     */
    public func release(): Bool {
        this.dispatchEvent(Event("release"))
        this.morphTexture = None
        return true
    }
}

// Float64 → Float32 IEEE754 little-endian 4 字节视图（同 Skeleton.computeBoneTexture 模式）。
// 用 LibC.malloc<Float32> 写入后以 CPointer<UInt32> reinterpret 读回位模式，再拆 4 字节。
private func float64ToFloat32Bytes(val: Float64): Array<UInt8> {
    let f = Float32(val)
    let bits = unsafe {
        let holder = AutoFreePtr<Float32>(LibC.malloc<Float32>())
        holder.get().write(f)
        let result = CPointer<UInt32>(holder.get()).read()
        holder.dispose()
        result
    }
    return Array<UInt8>(4, { k =>
        UInt8((bits >> (UInt32(k) * 8u32)) & 0xFFu32)
    })
}

// UInt32 IEEE754 位模式 → Float32 → Float64（反向 reinterpret）。
private func float32BitsToFloat64(bits: UInt32): Float64 {
    let f32 = unsafe {
        let holder = AutoFreePtr<UInt32>(LibC.malloc<UInt32>())
        holder.get().write(bits)
        let result = CPointer<Float32>(holder.get()).read()
        holder.dispose()
        result
    }
    return Float64(f32)
}
