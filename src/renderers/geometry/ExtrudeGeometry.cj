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
 * @file[zh-cn] 挤出几何体
 * @brief[zh-cn] Shape 二维轮廓沿深度方向挤出的几何体
 * @explain[zh-cn]
 * 完整实现：Shape 二维轮廓沿深度方向（z 轴）挤出。
 * 参考 JS 思路：前盖（z=0）/ 后盖（z=depth）/ 侧面（轮廓每段沿深度方向）。
 * 支持 bevel（bevelEnabled/bevelThickness/bevelSize/bevelOffset/bevelSegments/steps），
 * 移植自 three.js ExtrudeGeometry；未启用 bevel 时走平直挤出。
 * 简化：暂不支持 extrudePath（沿曲线挤出，明确忽略并记录日志）。
 *
 * @file[en] Extrude Geometry
 * @brief[en] Geometry extruded from a 2D Shape contour along the depth direction
 * @explain[en]
 * Full implementation: 2D Shape contour extruded along the depth direction (z-axis).
 * Reference JS approach: front cap (z=0) / back cap (z=depth) / side walls (each contour segment along depth).
 * Supports bevel (bevelEnabled/bevelThickness/bevelSize/bevelOffset/bevelSegments/steps), ported from
 * three.js ExtrudeGeometry; falls back to a straight extrusion when bevel is disabled.
 * Simplified: extrudePath (curve extrusion) is not supported yet (explicitly ignored with a log).
 */
package three.renderers.geometry

import three.renderers.buffer.*
import three.core.math.*
import three.utils.log.*
import three.utils.log.macros.*
import std.collection.*
import std.math.*

/**
 * @brief[zh-cn] 挤出几何体类：Shape 轮廓 + 深度挤出
 * @explain[zh-cn]
 * 将 Shape 二维轮廓沿深度方向挤出，生成前盖、后盖和侧面。
 *
 * @brief[en] Extrude geometry class: Shape contour + depth extrusion
 * @explain[en]
 * Extrudes a 2D Shape contour along the depth direction, generating front cap, back cap and side walls.
 */
public class ExtrudeGeometry <: BufferGeometry {
    public var parameters: HashMap<String, Any>

    /// 无参构造：默认矩形轮廓 + depth=1
    public init() {
        super()
        this.kind = "ExtrudeGeometry"
        this.parameters = HashMap<String, Any>()
        let shape = Shape([Vector3(-1.0, -1.0, 0.0), Vector3(1.0, -1.0, 0.0), Vector3(1.0, 1.0, 0.0),
            Vector3(-1.0, 1.0, 0.0)])
        let options = HashMap<String, Any>()
        options.add("depth", 1.0)
        this.parameters.add("shape", shape);
        this.parameters.add("options", options)
        _buildExtrude(this, shape, options)
    }

    public init(shape: Shape, options: HashMap<String, Any>) {
        super()
        this.kind = "ExtrudeGeometry"
        this.parameters = HashMap<String, Any>()
        this.parameters.add("shape", shape);
        this.parameters.add("options", options)
        _buildExtrude(this, shape, options)
    }
}

/// 顶层辅助：构建挤出数据（前/后盖 + 侧面 + 法线 + UV）
func _buildExtrude(g: ExtrudeGeometry, shape: Shape, options: HashMap<String, Any>): Unit {
    // 外轮廓点（z=0 平面 2D 轮廓）
    let contourArr = shape.getPoints(12)
    let contour2 = ArrayList<Vector2>()
    for (p in contourArr) {
        contour2.add(Vector2(p.x, p.y))
    }
    if (contour2.size < 3) {
        return
    } // 轮廓不足 3 点——空几何体

    // 孔洞轮廓（每个洞 >= 3 点才纳入三角化）
    let holesRaw = shape.getPointsHoles(12)
    let holes2 = ArrayList<ArrayList<Vector2>>()
    for (holeArr in holesRaw) {
        let h = ArrayList<Vector2>()
        for (p in holeArr) {
            h.add(Vector2(p.x, p.y))
        }
        if (h.size >= 3) {
            holes2.add(h)
        }
    }

    // 深度（options 或默认 1）
    var depth: Float64 = 1.0
    if (let Some(v) <- options.get("depth")) {
        if (v is Float64) {
            depth = (v as Float64).getOrThrow()
        }
    }
    // bevel 参数解析（三.js 语义）。未启用 bevel 时保持原有平直挤出路径不变。
    var bevelEnabled: Bool = false
    if (let Some(b) <- options.get("bevelEnabled")) {
        if (b is Bool) {
            bevelEnabled = (b as Bool).getOrThrow()
        }
    }
    var bevelThickness: Float64 = 0.2
    if (let Some(v) <- options.get("bevelThickness")) {
        if (v is Float64) {
            bevelThickness = (v as Float64).getOrThrow()
        }
    }
    var bevelSize: Float64 = bevelThickness - 0.1
    if (let Some(v) <- options.get("bevelSize")) {
        if (v is Float64) {
            bevelSize = (v as Float64).getOrThrow()
        }
    }
    var bevelOffset: Float64 = 0.0
    if (let Some(v) <- options.get("bevelOffset")) {
        if (v is Float64) {
            bevelOffset = (v as Float64).getOrThrow()
        }
    }
    var bevelSegments: Int64 = 3
    if (let Some(v) <- options.get("bevelSegments")) {
        if (v is Int64) {
            bevelSegments = (v as Int64).getOrThrow()
        }
    }
    var steps: Int64 = 1
    if (let Some(v) <- options.get("steps")) {
        if (v is Int64) {
            steps = (v as Int64).getOrThrow()
        }
    }
    if (options.contains("extrudePath")) {
        @LogWarn(["ExtrudeGeometry", "extrudePath is not supported yet, ignored"])
    }
    // 启用 bevel 且至少一段时，进入带倒角路径（移植自 three.js）
    if (bevelEnabled && bevelSegments >= 1) {
        _buildExtrudeBevel(g, contour2, holes2, depth, bevelThickness, bevelSize, bevelOffset, bevelSegments,
            steps)
        return
    }

    // 三角化：contour + holes 拼合后交给 earcut；该函数会就地去重尾点，
    // 故其后的 outerCount / allPoints 必须基于去重后的结果构建，才能与三角索引对齐。
    let tris = ShapeUtils.triangulateShape(contour2, holes2)
    let outerCount = contour2.size
    if (outerCount < 3) {
        return
    }

    // 拼合所有轮廓点（外层在前，孔洞依次在后），顺序与 triangulateShape 的索引空间一致
    let allPoints = ArrayList<Vector2>()
    for (p in contour2) {
        allPoints.add(p)
    }
    for (h in holes2) {
        for (p in h) {
            allPoints.add(p)
        }
    }
    let m = allPoints.size
    if (m < 3) {
        return
    }

    let positions = ArrayList<Float64>()
    let uvs = ArrayList<Float64>()
    // z=0 层（后盖）
    for (p in allPoints) {
        positions.add(p.x)
        positions.add(p.y)
        positions.add(0.0)
        uvs.add(p.x * 0.5 + 0.5)
        uvs.add(p.y * 0.5 + 0.5)
    }
    // z=depth 层（前盖）
    for (p in allPoints) {
        positions.add(p.x)
        positions.add(p.y)
        positions.add(depth)
        uvs.add(p.x * 0.5 + 0.5)
        uvs.add(p.y * 0.5 + 0.5)
    }

    let indices = ArrayList<Int64>()
    // 后盖（z=0，法线 -Z）：反向序
    for (tri in tris) {
        if (tri.size == 3) {
            indices.add(Int64(tri[2]))
            indices.add(Int64(tri[1]))
            indices.add(Int64(tri[0]))
        }
    }
    // 前盖（z=depth，法线 +Z）：正向序，偏移 m
    for (tri in tris) {
        if (tri.size == 3) {
            indices.add(Int64(tri[0]) + m)
            indices.add(Int64(tri[1]) + m)
            indices.add(Int64(tri[2]) + m)
        }
    }
    // 侧壁：外层轮廓（外法线）+ 每个孔洞（内法线，反向绕序）各生成一圈
    _addSideWall(indices, 0, outerCount, m, reverse: false)
    var holeStart = outerCount
    for (h in holes2) {
        _addSideWall(indices, holeStart, h.size, m, reverse: true)
        holeStart += h.size
    }

    let posArr = Array<Float64>(positions.size, {i => positions[i]})
    let uvArr = Array<Float64>(uvs.size, {i => uvs[i]})
    let idxArr = Array<Float64>(indices.size, {i => Float64(indices[i])})
    g.setIndex(BufferAttribute(idxArr, 1))
    g.setAttribute("position", BufferAttribute(posArr, 3))
    g.setAttribute("uv", BufferAttribute(uvArr, 2))
    // 法线：由 computeVertexNormals 按面 winding 自动计算
    // （前盖 +Z / 后盖 -Z / 外侧壁向外 / 孔洞侧壁向内）。
    g.computeVertexNormals()
}

/// 为一圈闭合轮廓（全局索引 [start, start+count)）生成侧壁四边形；m 为前后层偏移。
/// reverse=true 时反转绕序（孔洞侧壁法线朝内）。
func _addSideWall(indices: ArrayList<Int64>, start: Int64, count: Int64, m: Int64, reverse!: Bool): Unit {
    for (i in 0..count) {
        let j = start + i
        let prev = if (i == 0) {
            start + count - 1
        } else {
            start + i - 1
        }
        let a = j
        let b = prev
        let c = prev + m
        let d = j + m
        if (reverse) {
            indices.add(a)
            indices.add(d)
            indices.add(b)
            indices.add(b)
            indices.add(d)
            indices.add(c)
        } else {
            indices.add(a)
            indices.add(b)
            indices.add(d)
            indices.add(b)
            indices.add(c)
            indices.add(d)
        }
    }
}

/**
 * @brief 构建带倒角（bevel）的挤出几何体（移植自 three.js ExtrudeGeometry）。
 * @explain 将外轮廓与孔洞按 bevel 参数分成多层（底部倒角 → 主体 → 顶部倒角），
 * 逐层沿顶点位移方向内/外缩，并生成盖面与侧壁索引。使用索引化几何 + computeVertexNormals。
 * @param g 目标几何体
 * contourIn 原始外轮廓（未归一化）
 * holesIn 原始孔洞列表
 * depth 挤出深度
 * bevelThickness 倒角深度（z 向）
 * bevelSize 倒角尺寸（xy 向）
 * bevelOffset 倒角起始偏移
 * bevelSegments 倒角段数
 * steps 主体分段数
 */
func _buildExtrudeBevel(g: ExtrudeGeometry, contourIn: ArrayList<Vector2>,
    holesIn: ArrayList<ArrayList<Vector2>>, depth: Float64, bevelThickness: Float64, bevelSize: Float64,
    bevelOffset: Float64, bevelSegments: Int64, steps: Int64): Unit {
    // ---- 1. 方向归一化（对齐 three.js：外轮廓→顺时针；需要时孔洞→逆时针）----
    let contourArr = Array<Vector2>(contourIn.size, {i => contourIn[i]})
    let reverse = !ShapeUtils.isClockWise(contourArr)
    let contour = ArrayList<Vector2>()
    if (reverse) {
        var i = contourIn.size - 1
        while (i >= 0) {
            contour.add(contourIn[i])
            i -= 1
        }
    } else {
        for (p in contourIn) {
            contour.add(p)
        }
    }
    let holes = ArrayList<ArrayList<Vector2>>()
    for (hIn in holesIn) {
        let hArr = Array<Vector2>(hIn.size, {i => hIn[i]})
        let hList = ArrayList<Vector2>()
        if (reverse && ShapeUtils.isClockWise(hArr)) {
            var i = hIn.size - 1
            while (i >= 0) {
                hList.add(hIn[i])
                i -= 1
            }
        } else {
            for (p in hIn) {
                hList.add(p)
            }
        }
        holes.add(hList)
    }

    // ---- 2. 三角化（就地去除重复尾点，之后以去重后的 contour/holes 为准）----
    let tris = ShapeUtils.triangulateShape(contour, holes)
    let clen = contour.size
    if (clen < 3) {
        return
    }

    // ---- 3. 拼合顶点（外轮廓在前，孔洞依次在后）----
    let vertices = ArrayList<Vector2>()
    for (p in contour) {
        vertices.add(p)
    }
    for (h in holes) {
        for (p in h) {
            vertices.add(p)
        }
    }
    let vlen = vertices.size
    if (vlen < 3) {
        return
    }

    // ---- 4. 每个顶点的倒角位移方向（getBevelVec，顺时针外轮廓得到朝外方向）----
    let moves = ArrayList<Vector2>()
    var ci: Int64 = 0
    while (ci < clen) {
        let j = if (ci == 0) {
            clen - 1
        } else {
            ci - 1
        }
        let k = if (ci == clen - 1) {
            0
        } else {
            ci + 1
        }
        moves.add(_getBevelVec(contour[ci], contour[j], contour[k]))
        ci += 1
    }
    for (h in holes) {
        let hl = h.size
        var hi: Int64 = 0
        while (hi < hl) {
            let j = if (hi == 0) {
                hl - 1
            } else {
                hi - 1
            }
            let k = if (hi == hl - 1) {
                0
            } else {
                hi + 1
            }
            moves.add(_getBevelVec(h[hi], h[j], h[k]))
            hi += 1
        }
    }

    // ---- 5. 生成所有层（底部倒角 → 主体 → 顶部倒角），每层 vlen 个顶点 ----
    let pos = ArrayList<Float64>()
    let uvs = ArrayList<Float64>()
    var b: Int64 = 0
    while (b < bevelSegments) {
        let t = Float64(b) / Float64(bevelSegments)
        let zoff = bevelThickness * cos(t * PI / 2.0)
        let bs = bevelSize * sin(t * PI / 2.0) + bevelOffset
        _pushBevelLayer(pos, uvs, vertices, moves, bs, -zoff)
        b += 1
    }
    let bsBody = bevelSize + bevelOffset
    var s: Int64 = 0
    while (s <= steps) {
        let z = depth / Float64(steps) * Float64(s)
        _pushBevelLayer(pos, uvs, vertices, moves, bsBody, z)
        s += 1
    }
    b = bevelSegments - 1
    while (b >= 0) {
        let t = Float64(b) / Float64(bevelSegments)
        let zoff = bevelThickness * cos(t * PI / 2.0)
        let bs = bevelSize * sin(t * PI / 2.0) + bevelOffset
        _pushBevelLayer(pos, uvs, vertices, moves, bs, depth + zoff)
        b -= 1
    }

    // ---- 6. 索引：底盖（层 0，反向）/ 顶盖（最后一层，正向）/ 侧壁 ----
    let idx = ArrayList<Int64>()
    for (tri in tris) {
        if (tri.size == 3) {
            idx.add(Int64(tri[2]))
            idx.add(Int64(tri[1]))
            idx.add(Int64(tri[0]))
        }
    }
    let layerCount = steps + 1 + bevelSegments * 2
    let topOff = vlen * (layerCount - 1)
    for (tri in tris) {
        if (tri.size == 3) {
            idx.add(Int64(tri[0]) + topOff)
            idx.add(Int64(tri[1]) + topOff)
            idx.add(Int64(tri[2]) + topOff)
        }
    }
    let segs = steps + bevelSegments * 2
    _addBevelSideWalls(idx, clen, 0, segs, vlen)
    var holeOff: Int64 = clen
    for (h in holes) {
        _addBevelSideWalls(idx, h.size, holeOff, segs, vlen)
        holeOff += h.size
    }

    let posArr = Array<Float64>(pos.size, {i => pos[i]})
    let uvArr = Array<Float64>(uvs.size, {i => uvs[i]})
    let idxArr = Array<Float64>(idx.size, {i => Float64(idx[i])})
    g.setIndex(BufferAttribute(idxArr, 1))
    g.setAttribute("position", BufferAttribute(posArr, 3))
    g.setAttribute("uv", BufferAttribute(uvArr, 2))
    g.computeVertexNormals()
}

/// 向 pos/uvs 追加一层顶点：每个顶点沿 moves 方向位移 bs，置于 z 高度；UV 采用平面投影。
func _pushBevelLayer(pos: ArrayList<Float64>, uvs: ArrayList<Float64>, vertices: ArrayList<Vector2>,
    moves: ArrayList<Vector2>, bs: Float64, z: Float64): Unit {
    for (i in 0..vertices.size) {
        let v = vertices[i]
        let mv = moves[i]
        let x = v.x + mv.x * bs
        let y = v.y + mv.y * bs
        pos.add(x)
        pos.add(y)
        pos.add(z)
        uvs.add(x * 0.5 + 0.5)
        uvs.add(y * 0.5 + 0.5)
    }
}

/// 为一圈轮廓在相邻层之间生成侧壁四边形；layeroffset 为该圈在层内的起始偏移。
func _addBevelSideWalls(idx: ArrayList<Int64>, ringLen: Int64, layeroffset: Int64, segs: Int64, vlen: Int64): Unit {
    var i = ringLen - 1
    while (i >= 0) {
        let j = i
        let k = if (i == 0) {
            ringLen - 1
        } else {
            i - 1
        }
        var s: Int64 = 0
        while (s < segs) {
            let slen1 = vlen * s
            let slen2 = vlen * (s + 1)
            let a = layeroffset + j + slen1
            let bb = layeroffset + k + slen1
            let c = layeroffset + k + slen2
            let d = layeroffset + j + slen2
            idx.add(a)
            idx.add(bb)
            idx.add(d)
            idx.add(bb)
            idx.add(c)
            idx.add(d)
            s += 1
        }
        i -= 1
    }
}

/// 计算顶点倒角位移方向（移植自 three.js ExtrudeGeometry.getBevelVec）。
/// 顺时针外轮廓下返回朝外方向；尖角不归一化以保持锐利，过大时按阈值收缩。
func _getBevelVec(inPt: Vector2, inPrev: Vector2, inNext: Vector2): Vector2 {
    let vPrevX = inPt.x - inPrev.x
    let vPrevY = inPt.y - inPrev.y
    let vNextX = inNext.x - inPt.x
    let vNextY = inNext.y - inPt.y
    let vPrevLensq = vPrevX * vPrevX + vPrevY * vPrevY
    let collinear0 = vPrevX * vNextY - vPrevY * vNextX
    let eps = 2.220446049250313e-16
    var transX: Float64 = 0.0
    var transY: Float64 = 0.0
    var shrinkBy: Float64 = 1.0
    if (abs(collinear0) > eps) {
        let vPrevLen = sqrt(vPrevLensq)
        let vNextLen = sqrt(vNextX * vNextX + vNextY * vNextY)
        let prevShiftX = inPrev.x - vPrevY / vPrevLen
        let prevShiftY = inPrev.y + vPrevX / vPrevLen
        let nextShiftX = inNext.x - vNextY / vNextLen
        let nextShiftY = inNext.y + vNextX / vNextLen
        let sf = ((nextShiftX - prevShiftX) * vNextY - (nextShiftY - prevShiftY) * vNextX) /
            (vPrevX * vNextY - vPrevY * vNextX)
        transX = prevShiftX + vPrevX * sf - inPt.x
        transY = prevShiftY + vPrevY * sf - inPt.y
        let transLensq = transX * transX + transY * transY
        if (transLensq <= 2.0) {
            return Vector2(transX, transY)
        } else {
            shrinkBy = sqrt(transLensq / 2.0)
        }
    } else {
        // 共线特例：判断同向（直行）还是反向（尖刺）
        var directionEq = false
        if (vPrevX > eps) {
            if (vNextX > eps) {
                directionEq = true
            }
        } else if (vPrevX < -eps) {
            if (vNextX < -eps) {
                directionEq = true
            }
        } else {
            let sp = if (vPrevY > 0.0) {
                1
            } else if (vPrevY < 0.0) {
                -1
            } else {
                0
            }
            let sn = if (vNextY > 0.0) {
                1
            } else if (vNextY < 0.0) {
                -1
            } else {
                0
            }
            if (sp == sn) {
                directionEq = true
            }
        }
        if (directionEq) {
            transX = -vPrevY
            transY = vPrevX
            shrinkBy = sqrt(vPrevLensq)
        } else {
            transX = vPrevX
            transY = vPrevY
            shrinkBy = sqrt(vPrevLensq / 2.0)
        }
    }
    if (shrinkBy == 0.0) {
        return Vector2(0.0, 0.0)
    }
    return Vector2(transX / shrinkBy, transY / shrinkBy)
}
