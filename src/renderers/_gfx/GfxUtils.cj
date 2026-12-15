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
 * @file[zh-cn] GfxUtils gfx 编组工具类
 * @brief[zh-cn] gfx 层纯函数编组工具（格式翻译 / blend state 位组合）
 * @explain[zh-cn] 供引擎核心与外部自定义 pass（含测试项目中的具体效果 pass）复用：
 *         - format：后端纹理格式数值 → Gfx 纹理格式（值域 = 引擎实际使用的格式成员），
 *           供 EngineRenderTarget 等资源对象把 public 构造器收到的后端格式数值翻译回抽象层枚举；
 *         - blendFunc：构建 GPU blend state 值（纯函数，无后端状态），对照 bgfx defines.h：
 *           BGFX_STATE_BLEND_FUNC_SEPARATE(srcRGB, dstRGB, srcA, dstA) =
 *           ((srcRGB | (dstRGB << 4))) | (((srcA | (dstA << 4))) << 8)
 *           注意：不能直接 OR 三个 BLEND_* 常量——那会把 src/dst factor 合并成单一 factor
 *           （0x7000），导致 alpha blend 完全失效（渲染为不透明）。
 *         全部为纯计算，不触达渲染后端，可在任何阶段安全调用。
 *
 * @file[en] GfxUtils gfx marshalling utility class
 * @brief[en] Pure-function gfx utilities (format translation / blend state bit composition)
 * @explain[en] For engine-core and external custom passes (including the concrete effect passes
 * in test projects):
 *         - format: backend texture-format value → Gfx texture format (domain = the format members
 *           the engine actually uses); lets resource objects like EngineRenderTarget translate the
 *           backend format value received by their public constructors back to the abstract enum;
 *         - blendFunc: builds a GPU blend state value (pure function, no backend state), mirroring
 *           bgfx defines.h BGFX_STATE_BLEND_FUNC_SEPARATE; do not directly OR the three BLEND_*
 *           constants — that would collapse the src/dst factors into one (0x7000), making alpha
 *           blend fail completely (rendered opaque).
 *         All are pure computations that never touch the render backend and are safe at any stage.
 * @package three.renderers._gfx
 */
protected package three.renderers._gfx

/**
 * @brief[zh-cn] gfx 编组工具类（仅静态方法，无实例状态）
 *
 * @brief[en] gfx marshalling utilities (static methods only, no instance state)
 */
public class GfxUtils {
    /**
     * @brief[zh-cn] 后端纹理格式数值 → Gfx 纹理格式（值域 = 引擎实际使用的格式成员）
     * @param[zh-cn] v 后端格式数值
     * @return[zh-cn] 抽象层纹理格式枚举（未知值回退 RGBA8）
     *
     * @brief[en] Backend texture-format value → Gfx texture format
     * @param[en] v The backend format value
     * @return[en] The abstract texture-format enum (unknown values fall back to RGBA8)
     */
    public static func format(v: UInt32): GfxTextureFormat {
        match (v) {
            case 0u32 => GfxTextureFormat.BC1
            case 1u32 => GfxTextureFormat.BC2
            case 2u32 => GfxTextureFormat.BC3
            case 3u32 => GfxTextureFormat.BC4
            case 5u32 => GfxTextureFormat.BC5
            case 7u32 => GfxTextureFormat.BC6H
            case 9u32 => GfxTextureFormat.BC7
            case 10u32 => GfxTextureFormat.ETC1
            case 11u32 => GfxTextureFormat.ETC2
            case 12u32 => GfxTextureFormat.ETC2A
            case 27u32 => GfxTextureFormat.ASTC4X4
            case 28u32 => GfxTextureFormat.ASTC5X4
            case 29u32 => GfxTextureFormat.ASTC5X5
            case 30u32 => GfxTextureFormat.ASTC6X5
            case 31u32 => GfxTextureFormat.ASTC6X6
            case 32u32 => GfxTextureFormat.ASTC8X5
            case 33u32 => GfxTextureFormat.ASTC8X6
            case 34u32 => GfxTextureFormat.ASTC8X8
            case 35u32 => GfxTextureFormat.ASTC10X5
            case 36u32 => GfxTextureFormat.ASTC10X6
            case 37u32 => GfxTextureFormat.ASTC10X8
            case 38u32 => GfxTextureFormat.ASTC10X10
            case 39u32 => GfxTextureFormat.ASTC12X10
            case 40u32 => GfxTextureFormat.ASTC12X12
            case 43u32 => GfxTextureFormat.A8
            case 44u32 => GfxTextureFormat.R8
            case 48u32 => GfxTextureFormat.R16
            case 49u32 => GfxTextureFormat.R16I
            case 51u32 => GfxTextureFormat.R16F
            case 56u32 => GfxTextureFormat.RG8
            case 63u32 => GfxTextureFormat.RG16F
            case 65u32 => GfxTextureFormat.RG32I
            case 72u32 => GfxTextureFormat.RGB9E5F
            case 74u32 => GfxTextureFormat.RGBA8
            case 81u32 => GfxTextureFormat.RGBA16F
            case 83u32 => GfxTextureFormat.RGBA32I
            case 85u32 => GfxTextureFormat.RGBA32F
            case 94u32 => GfxTextureFormat.RG11B10F
            case 97u32 => GfxTextureFormat.D24
            case 98u32 => GfxTextureFormat.D24S8
            case 99u32 => GfxTextureFormat.D32
            case 102u32 => GfxTextureFormat.D32F
            case _ => GfxTextureFormat.RGBA8
        }
    }

    /**
     * @brief[zh-cn] 构建 GPU blend state 值（纯函数，无后端状态）
     * @param[zh-cn] srcFactor 源因子（STATE_BLEND_* 常量，已 <<12）
     * @param[zh-cn] dstFactor 目标因子（STATE_BLEND_* 常量，已 <<12）
     * @return[zh-cn] 完整的 blend state 值
     *
     * @brief[en] Builds a GPU blend state value (pure function, no backend state)
     * @param[en] srcFactor Source factor (STATE_BLEND_* constant, already <<12)
     * @param[en] dstFactor Destination factor (STATE_BLEND_* constant, already <<12)
     * @return[en] The complete blend state value
     */
    public static func blendFunc(srcFactor: UInt64, dstFactor: UInt64): UInt64 {
        // BGFX_STATE_BLEND_FUNC_SEPARATE(src, dst, src, dst)
        let rgbPart = srcFactor | (dstFactor << 4u64)
        let alphaPart = rgbPart << 8u64
        return rgbPart | alphaPart
    }
}
