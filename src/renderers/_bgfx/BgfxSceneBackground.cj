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
 * @file[zh-cn] BgfxSceneBackground 场景背景（纹理/天空盒）渲染
 * @brief[zh-cn] 在 beginRender 之后、场景物体之前绘制 scene.background
 * @explain[zh-cn]
 * 当 scene.background 为 Texture 时用全屏四边形采样 2D 纹理；为 CubeTexture 时用
 * 全屏四边形 + 逆 view-proj 反算视线方向采样立方体贴图（天空盒）。Color/None 由
 * Background.render 的清屏路径处理，本实现对其为 no-op。
 * 复用 blitQuad（NDC 顶点 + uv）与 ShaderLibs 的 background_tex / background_cube。
 *
 * @file[en] BgfxSceneBackground scene background (texture/skybox) rendering
 * @brief[en] Draws scene.background after beginRender and before scene objects
 * @explain[en]
 * When scene.background is a Texture, a full-screen quad samples the 2D texture; when a
 * CubeTexture, a full-screen quad reconstructs the view ray via inverse view-proj and samples
 * the cube map (skybox). Color/None are handled by Background.render's clear path and are
 * no-ops here. Reuses blitQuad (NDC position + uv) and ShaderLibs background_tex / background_cube.
 *
 * @package three.renderers._bgfx
 */
protected package three.renderers._bgfx
import three.core._interfaces.IBackground
import three.core.math.*
import three.renderers._gfx.*
import three.renderers.shaders.*
import three.renderers.textures.*
import three.utils.constants.*
import three.utils.log.*
import three.utils.log.macros.*
import three.utils.memory.*
import three._vendor.bgfx4cj.bgfx.*
import std.math.*

extend BgfxBackend {
    /**
     * @brief[zh-cn] 绘制场景背景（Texture → 全屏四边形；CubeTexture → 天空盒）
     * @explain[zh-cn] Color/None 由清屏路径处理，本方法对它们 no-op。
     * @param[zh-cn] bg 场景背景
     * viewId 目标视图 ID
     * view 相机 view 矩阵（16 Float64，列主序）
     * proj 相机 projection 矩阵（16 Float64，列主序）
     * width 视口宽（当前未使用，全屏四边形直接覆盖 NDC）
     * height 视口高
     *
     * @brief[en] Draw the scene background (Texture → full-screen quad; CubeTexture → skybox)
     * @explain[en] Color/None are handled by the clear path and are no-ops here.
     * @param[en] bg Scene background
     * viewId Target view ID
     * view Camera view matrix (16 Float64, column-major)
     * proj Camera projection matrix (16 Float64, column-major)
     * width Viewport width (currently unused; the full-screen quad covers NDC directly)
     * height Viewport height
     */
    public func renderBackground(bg: Option<IBackground>, viewId: UInt16, view: Array<Float64>, proj: Array<Float64>,
        width: UInt16, height: UInt16): Unit {
        if (let Some(b) <- bg) {
            match (b) {
                // CubeTexture 是 Texture 的子类，须先匹配
                case ct: CubeTexture => this._renderBackgroundCube(ct, viewId, view, proj)
                case t: Texture => this._renderBackgroundTexture(t, viewId)
                case _ => ()
            }
        }
    }

    /**
     * @brief[zh-cn] 2D 纹理背景：全屏四边形采样纹理
     * @param[zh-cn] tex 背景纹理
     * viewId 目标视图 ID
     *
     * @brief[en] 2D texture background: full-screen quad sampling the texture
     * @param[en] tex Background texture
     * viewId Target view ID
     */
    private func _renderBackgroundTexture(tex: Texture, viewId: UInt16): Unit {
        let spOpt = ShaderLibs.get("background_tex")
        if (let Some(sp) <- spOpt) {
            if (sp.programHandle.idx == 65535u16) {
                sp.compileBgfx()
            }
            let prog = sp.programHandle
            if (prog.idx == 65535u16) {
                @LogWarn(["bg", "background_tex shader compile failed"])
                return
            }
            let handle = this._getOrUploadBackgroundTex(tex)
            if (handle.idx == 65535u16) {
                @LogWarn(["bg", "background 2D texture upload failed"])
                return
            }
            this.blitQuad.ensureBlitVB()
            if (let Some(vb) <- this.blitQuad._blitVB && let Some(ib) <- this.blitQuad._blitIB &&
                let Some(layout) <- this.blitQuad._blitLayout) {
                let sampler = this.uniforms.createUniform("backgroundSampler", GfxUniformType.Sampler)
                bgfx_set_texture_cj(0u8, toBgfx(sampler), handle, 0u32)
                bgfx_set_vertex_buffer_with_layout_cj(0u8, vb, 0u32, 0xFFFFFFFFu32, layout)
                bgfx_set_index_buffer_cj(ib, 0u32, 0xFFFFFFFFu32)
                // 全屏四边形无深度测试（背景最先绘制，物体随后覆盖）
                let state: UInt64 = BgfxConstants.WRITE_RGB | BgfxConstants.WRITE_A | BgfxConstants.FRONT_CCW
                bgfx_set_state_cj(state, 0x00000000u32)
                bgfx_submit_cj(viewId, prog, 0u32, 0xFFu8)
            }
        } else {
            @LogWarn(["bg", "background_tex shader not registered"])
        }
    }

    /**
     * @brief[zh-cn] 获取或上传 2D 背景纹理句柄（按 uuid 缓存，来源变化时重传）
     * @param[zh-cn] tex 背景纹理
     * @return[zh-cn] bgfx 纹理句柄（失败为 65535）
     *
     * @brief[en] Get or upload the 2D background texture handle (cached by uuid, re-uploaded on change)
     * @param[en] tex Background texture
     * @return[en] bgfx texture handle (65535 on failure)
     */
    private func _getOrUploadBackgroundTex(tex: Texture): TextureHandle {
        if (let Some(h) <- this._bgTexHandle) {
            if (this._bgTexUuid == tex.uuid && this._bgTexVersion == tex.version) {
                return h
            }
            // 来源或内容变化（needsUpdate 递增 version）：销毁旧句柄后重传
            bgfx_destroy_texture_cj(h)
            this._bgTexHandle = None
        }
        let h = this._uploadMaterialTexture(tex)
        if (h.idx != 65535u16) {
            this._bgTexHandle = Some(h)
            this._bgTexUuid = tex.uuid
            this._bgTexVersion = tex.version
        }
        return h
    }

    /**
     * @brief[zh-cn] cube 天空盒背景：全屏四边形 + 逆 view-proj 反算方向采样 cube
     * @param[zh-cn] ct 立方体贴图
     * viewId 目标视图 ID
     * view 相机 view 矩阵
     * proj 相机 projection 矩阵
     *
     * @brief[en] Cube skybox background: full-screen quad + inverse view-proj ray sampling the cube
     * @param[en] ct Cube texture
     * viewId Target view ID
     * view Camera view matrix
     * proj Camera projection matrix
     */
    private func _renderBackgroundCube(ct: CubeTexture, viewId: UInt16, view: Array<Float64>,
        proj: Array<Float64>): Unit {
        let spOpt = ShaderLibs.get("background_cube")
        if (let Some(sp) <- spOpt) {
            if (sp.programHandle.idx == 65535u16) {
                sp.compileBgfx()
            }
            let prog = sp.programHandle
            if (prog.idx == 65535u16) {
                @LogWarn(["bg", "background_cube shader compile failed"])
                return
            }
            let cubeHandle = this._getOrUploadBackgroundCube(ct)
            if (!cubeHandle.isValid) {
                @LogWarn(["bg", "background cube upload failed"])
                return
            }
            this.blitQuad.ensureBlitVB()
            if (let Some(vb) <- this.blitQuad._blitVB && let Some(ib) <- this.blitQuad._blitIB &&
                let Some(layout) <- this.blitQuad._blitLayout) {
                // 逆 view-proj（proj * view 的逆），供 VS 从远平面反投影求方向
                let viewM = Matrix4().fromArray(view)
                let projM = Matrix4().fromArray(proj)
                let invArr = projM.multiply(viewM).invert().elements
                let uInv = this.uniforms.createUniform("u_invViewProj", GfxUniformType.Mat4)
                this._uMem64.writeFloats(invArr, 16)
                bgfx_set_uniform_cj(toBgfx(uInv), unsafe { CPointer<Unit>(this._uMem64.data()) }, 1u16)

                let uCube = this.uniforms.createUniform("tCube", GfxUniformType.Sampler)
                bgfx_set_texture_cj(0u8, toBgfx(uCube), toBgfx(cubeHandle), 0u32)

                bgfx_set_vertex_buffer_with_layout_cj(0u8, vb, 0u32, 0xFFFFFFFFu32, layout)
                bgfx_set_index_buffer_cj(ib, 0u32, 0xFFFFFFFFu32)
                // 全屏四边形无深度测试（背景最先绘制，物体随后覆盖）
                let state: UInt64 = BgfxConstants.WRITE_RGB | BgfxConstants.WRITE_A | BgfxConstants.FRONT_CCW
                bgfx_set_state_cj(state, 0x00000000u32)
                bgfx_submit_cj(viewId, prog, 0u32, 0xFFu8)
            }
        } else {
            @LogWarn(["bg", "background_cube shader not registered"])
        }
    }

    /**
     * @brief[zh-cn] 获取或上传 cube 背景纹理句柄（按 uuid 缓存，来源变化时重传）
     * @param[zh-cn] ct 立方体贴图（需 6 面 images 数据）
     * @return[zh-cn] Gfx 纹理句柄（失败为 INVALID）
     *
     * @brief[en] Get or upload the cube background texture handle (cached by uuid, re-uploaded on change)
     * @param[en] ct Cube texture (requires 6-face images data)
     * @return[en] Gfx texture handle (INVALID on failure)
     */
    private func _getOrUploadBackgroundCube(ct: CubeTexture): GfxTextureHandle {
        if (let Some(h) <- this._bgCubeHandle) {
            if (this._bgCubeUuid == ct.uuid && this._bgCubeVersion == ct.version) {
                return h
            }
            this.destroyTexture(h)
            this._bgCubeHandle = None
        }
        let imgs = ct.images
        if (imgs.size < 6) {
            @LogWarn(["bg", "cube background images < 6 faces"])
            return GfxTextureHandle.INVALID
        }
        let face0 = imgs[0]
        if (face0.size <= 0) {
            return GfxTextureHandle.INVALID
        }
        let side = Int64(sqrt(Float64(face0.size / 4)))
        if (side <= 0) {
            return GfxTextureHandle.INVALID
        }
        let perFace = Int64(side) * Int64(side) * 4
        let total = perFace * 6
        let data = Array<UInt8>(total, {_ => 0u8})
        for (f in 0..6) {
            let face = imgs[f]
            let base = f * perFace
            for (i in 0..perFace) {
                if (i < face.size) {
                    data[base + i] = face[i]
                }
            }
        }
        let mem = PtrArray<UInt8>(data)
        let flags: UInt64 = GfxTextureFlag.SAMPLER_U_CLAMP | GfxTextureFlag.SAMPLER_V_CLAMP
        let h = this.createTextureCube(UInt16(side), false, 1u16, GfxTextureFormat.RGBA8, flags, Some(mem))
        if (h.isValid) {
            this._bgCubeHandle = Some(h)
            this._bgCubeUuid = ct.uuid
            this._bgCubeVersion = ct.version
            @LogDebug(["bg", "cube background uploaded side=${side}"])
        }
        return h
    }
}
