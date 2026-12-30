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
 * @file[zh-cn] ShadowLightDispatch  阴影 sampler 常量下标分派代码生成器
 * @brief[zh-cn] 按配置的最大光源数，把 shader chunk 中的模板块展开为常量下标访问代码
 * @explain[zh-cn] GLSL ES 3.00（WebGL2）禁止用动态下标索引 sampler 数组（如
 * pointShadowMap[i]），而桌面 HLSL / SPIR-V 允许。为同时满足 WebGL2 编译约束与
 * “光源数量上限可配置”，chunk 中只保留一份模板块：
 *
 *   // @bgfx-shadow-dispatch-begin <kind>
 *   ... GLSL 语句，索引位置写 {i} ...
 *   // @bgfx-shadow-dispatch-end
 *
 * 编译前由本类按配置的最大光源数展开为 N 条常量下标分支（kind 对应关系）：
 *   point/spot/dir/spotMap → 循环内 if (i == 0) ... else if (i == 1) ... 链
 *   maskPoint/maskSpot/maskDir → 逐条累乘段（供 getShadowMask() 使用）
 *
 * 上限取自编译 defines 中的 NUM_*_LIGHT_SHADOWS_MAX（由 BgfxBackend 的
 * maxDirShadows / maxPointShadows / maxSpotShadows 配置生成），缺失时退回
 * SamplerStages 的默认上限。每条分支再以 `#if NUM_*_LIGHT_SHADOWS > k` 包裹，
 * 由着色器预处理器按本帧实际光源数裁剪，因此配置 4 只生成 4 条分支，实际只有
 * 1 盏阴影光源时仅保留第 0 条；改配置无需修改任何 GLSL。
 *
 * @file[en] ShadowLightDispatch  Shadow sampler constant-index dispatch code generator
 * @brief[en] Expands shader chunk template blocks into constant-index code based on the
 * configured maximum light counts
 * @explain[en] GLSL ES 3.00 (WebGL2) forbids dynamically indexing sampler arrays (e.g.
 * pointShadowMap[i]), while desktop HLSL/SPIR-V allows it. To satisfy WebGL2 and keep
 * the light-count limit configurable, chunks keep a single template block delimited by
 * `// @bgfx-shadow-dispatch-begin <kind>` / `// @bgfx-shadow-dispatch-end` with `{i}` as
 * the index placeholder. Before compilation this class expands it into N constant-index
 * branches using NUM_*_LIGHT_SHADOWS_MAX from the compile defines (generated from
 * BgfxBackend.maxDirShadows / maxPointShadows / maxSpotShadows), falling back to the
 * SamplerStages defaults. Each branch is guarded by `#if NUM_*_LIGHT_SHADOWS > k` so the
 * preprocessor keeps only the branches needed by the actual light count of the variant.
 *
 * @package three.renderers.shaders
 */
package three.renderers.shaders

import std.collection.*
import std.convert.*

/**
 * @brief[zh-cn] 阴影 sampler 常量下标分派代码生成器
 *
 * @brief[en] Shadow sampler constant-index dispatch code generator
 */
public class ShadowLightDispatch {
    /**
     * @brief[zh-cn] 生成块起始行前缀（chunk 中以 GLSL 注释形式声明，后接类别名）
     *
     * @brief[en] Start-line prefix of a dispatch block (GLSL comment followed by the kind name)
     */
    public static let BLOCK_BEGIN_PREFIX: String = "// @bgfx-shadow-dispatch-begin "

    /**
     * @brief[zh-cn] 生成块结束行标记
     *
     * @brief[en] End-line marker of a dispatch block
     */
    public static let BLOCK_END: String = "// @bgfx-shadow-dispatch-end"

    /**
     * @brief[zh-cn] 模板块中的下标占位符
     *
     * @brief[en] Index placeholder inside template blocks
     */
    public static let INDEX_PLACEHOLDER: String = "{i}"

    public init() {}

    /**
     * @brief[zh-cn] 展开着色器源码中的全部阴影分派模板块
     * @param[zh-cn] source 着色器源码（可含或不含模板块）
     * extraDefines 本次编译的 defines（读取 NUM_*_LIGHT_SHADOWS_MAX）
     * @return[zh-cn] 展开后的着色器源码（无模板块时原样返回）
     *
     * @brief[en] Expands every shadow-dispatch template block in the shader source
     * @param[en] source Shader source (may or may not contain template blocks)
     * extraDefines Compile defines for this variant (read NUM_*_LIGHT_SHADOWS_MAX)
     * @return[en] Expanded shader source (returned unchanged when no block is present)
     */
    public static func expand(source: String, extraDefines: Array<String>): String {
        if (!source.contains(BLOCK_BEGIN_PREFIX)) {
            return source
        }
        let maxDir = maxFromDefines(extraDefines, "NUM_DIR_LIGHT_SHADOWS_MAX", SamplerStages.MAX_DIR_SHADOW)
        let maxSpot = maxFromDefines(extraDefines, "NUM_SPOT_LIGHT_SHADOWS_MAX", SamplerStages.MAX_SPOT_SHADOW)
        let maxPoint = maxFromDefines(extraDefines, "NUM_POINT_LIGHT_SHADOWS_MAX", SamplerStages.MAX_POINT_SHADOW)

        let lines = source.split("\n")
        let out = StringBuilder()
        var firstLine = true
        var i = 0
        while (i < lines.size) {
            let line = lines[i]
            let trimmed = line.trimAsciiStart()
            if (trimmed.startsWith(BLOCK_BEGIN_PREFIX)) {
                let kind = trimmed[BLOCK_BEGIN_PREFIX.size..].trimAscii()
                var endIdx = -1
                for (j in (i + 1)..lines.size) {
                    if (lines[j].trimAsciiStart().startsWith(BLOCK_END)) {
                        endIdx = j
                        break
                    }
                }
                if (endIdx > 0) {
                    let stripped = line.trimAsciiStart()
                    let indentLen = line.size - stripped.size
                    let indent = if (indentLen > 0) { line[0..indentLen] } else { "" }
                    let generated = generateBlock(kind, indent, lines[i + 1..endIdx], maxDir, maxSpot, maxPoint)
                    if (let Some(text) <- generated) {
                        if (!firstLine) {
                            out.append("\n")
                        }
                        out.append(text)
                        firstLine = false
                        i = endIdx + 1
                        continue
                    }
                }
            }
            if (!firstLine) {
                out.append("\n")
            }
            out.append(line)
            firstLine = false
            i += 1
        }
        return out.toString()
    }

    /**
     * @brief[zh-cn] 从编译 defines 中读取某个上限定义的值（如 NUM_DIR_LIGHT_SHADOWS_MAX=4）
     * @param[zh-cn] defines 编译 defines 数组
     * defineName 定义名（不含 '='）
     * fallback 未定义或解析失败时的回退值
     * @return[zh-cn] 解析出的上限值（非负）
     *
     * @brief[en] Reads a maximum-count define from the compile defines (e.g. NUM_DIR_LIGHT_SHADOWS_MAX=4)
     * @param[en] defines Compile defines array
     * defineName Define name (without '=')
     * fallback Value used when absent or unparsable
     * @return[en] Parsed maximum count (non-negative)
     */
    public static func maxFromDefines(defines: Array<String>, defineName: String, fallback: Int64): Int64 {
        let prefix = defineName + "="
        for (d in defines) {
            if (d.startsWith(prefix)) {
                if (let Some(v) <- Int64.tryParse(d[prefix.size..])) {
                    if (v >= 0) {
                        return v
                    }
                }
            }
        }
        return fallback
    }

    /**
     * @brief[zh-cn] 生成单个模板块的展开文本
     * @explain[zh-cn] 按 kind 选择计数宏、生成上限与组织形式：
     * - point/spot/dir/spotMap：循环内 if/else-if 常量下标分派（避免动态索引 sampler 数组）
     * - maskPoint/maskSpot/maskDir：顺序累乘段（getShadowMask 无循环下标）
     * 每条分支外层包裹 `#if <countMacro> > k`，按实际光源数裁剪。
     * @return[zh-cn] 展开文本；未知 kind 返回 None（调用方保留原始行）
     *
     * @brief[en] Generates the expanded text of one template block
     * @explain[en] Chooses the count macro, maximum count and form by kind:
     * - point/spot/dir/spotMap: constant-index if/else-if dispatch inside the light loop
     * - maskPoint/maskSpot/maskDir: sequential multiply segments for getShadowMask()
     * Each branch is guarded by `#if <countMacro> > k` so unused ones are preprocessed away.
     * @return[en] Expanded text; None for unknown kinds (the caller keeps the raw lines)
     */
    private static func generateBlock(kind: String, indent: String, body: Array<String>,
                                      maxDir: Int64, maxSpot: Int64, maxPoint: Int64): Option<String> {
        var countMacro = ""
        var maxCount: Int64 = 0
        var dispatch = false
        match (kind) {
            case "point" =>
                countMacro = "NUM_POINT_LIGHT_SHADOWS"
                maxCount = maxPoint
                dispatch = true
            case "spot" =>
                countMacro = "NUM_SPOT_LIGHT_SHADOWS"
                maxCount = maxSpot
                dispatch = true
            case "dir" =>
                countMacro = "NUM_DIR_LIGHT_SHADOWS"
                maxCount = maxDir
                dispatch = true
            case "spotMap" =>
                countMacro = "NUM_SPOT_LIGHT_MAPS"
                maxCount = maxSpot
                dispatch = true
            case "maskPoint" =>
                countMacro = "NUM_POINT_LIGHT_SHADOWS"
                maxCount = maxPoint
                dispatch = false
            case "maskSpot" =>
                countMacro = "NUM_SPOT_LIGHT_SHADOWS"
                maxCount = maxSpot
                dispatch = false
            case "maskDir" =>
                countMacro = "NUM_DIR_LIGHT_SHADOWS"
                maxCount = maxDir
                dispatch = false
            case _ => return None
        }
        // 上限为 0：不生成任何分支（外层 #if 守卫同样不会成立）
        if (maxCount <= 0) {
            return Some("")
        }
        let out = StringBuilder()
        for (k in 0..maxCount) {
            let kStr = k.toString()
            if (k > 0) {
                out.append("\n")
            }
            out.append(indent + "#if " + countMacro + " > " + kStr + "\n")
            if (dispatch) {
                let keyword = if (k == 0) { "if" } else { "else if" }
                out.append(indent + keyword + " ( i == " + kStr + " )\n")
                out.append(indent + "{\n")
                for (line in body) {
                    out.append(line.replace(INDEX_PLACEHOLDER, kStr) + "\n")
                }
                out.append(indent + "}\n")
            } else {
                for (line in body) {
                    out.append(line.replace(INDEX_PLACEHOLDER, kStr) + "\n")
                }
            }
            out.append(indent + "#endif")
        }
        return Some(out.toString())
    }
}
