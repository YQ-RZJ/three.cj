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
 * @file[zh-cn] 3D 计算纹理绑定
 * @brief[zh-cn] 计算着色器的 3D 图像（storage image）绑定描述
 * @explain[zh-cn] ComputeTexture3DBinding 把一张 Storage3DTexture 绑定到计算着色器的
 * 3D 图像槽位（stage 从 0 起，与存储缓冲/2D 图像共用同一 stage 索引空间，调用方需自行避让）。
 *
 * @file[en] Compute 3D texture binding
 * @brief[en] 3D storage-image binding description for compute shaders
 * @explain[en] ComputeTexture3DBinding binds a Storage3DTexture to a compute shader 3D image slot
 * (stage starts at 0 and shares the same stage index space with storage buffers and 2D images;
 * callers must avoid collisions).
 */
package three.renderers.common

import three.renderers._gfx.GfxAccess

/**
 * @brief[zh-cn] 3D 计算纹理绑定
 * @explain[zh-cn] 图像槽位 + 3D 存储纹理 + 访问模式。
 *
 * @brief[en] Compute 3D texture binding
 * @explain[en] Image slot plus 3D storage texture and access mode.
 */
public class ComputeTexture3DBinding {
    /**
     * @brief[zh-cn] 图像槽位（从 0 起，与存储缓冲/2D 图像同域）
     *
     * @brief[en] Image slot (starting at 0, same domain as storage buffers and 2D images)
     */
    public var slot: Int64

    /**
     * @brief[zh-cn] 绑定的 3D 存储纹理
     *
     * @brief[en] Bound 3D storage texture
     */
    public var texture: Storage3DTexture

    /**
     * @brief[zh-cn] 访问模式（Write / ReadWrite / Read）
     *
     * @brief[en] Access mode (Write / ReadWrite / Read)
     */
    public var access: GfxAccess

    /**
     * @brief[zh-cn] 构造 3D 计算纹理绑定
     * @param[zh-cn] slot 图像槽位
     * texture 3D 存储纹理
     * access 访问模式，默认 Write（计算写入）
     *
     * @brief[en] Constructs a compute 3D texture binding
     * @param[en] slot Image slot
     * texture 3D storage texture
     * access Access mode, defaults to Write (compute writes)
     */
    public init(slot: Int64, texture: Storage3DTexture, access!: GfxAccess = GfxAccess.Write) {
        this.slot = slot
        this.texture = texture
        this.access = access
    }
}
