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
 * @file[zh-cn] 计算管线
 * @brief[zh-cn] 计算着色器管线，继承 Pipeline 用于 GPU 计算任务
 * @explain[zh-cn]
 * ComputePipeline 继承自 Pipeline，用于管理 GPU 计算着色器管线。
 * 包含计算着色器代码、编译宏定义与 workgroup 尺寸，由后端（如 bgfx）执行
 * compute dispatch；dispatchGroups 按 workgroup 尺寸把元素数换算为组数。
 *
 * @file[en] ComputePipeline
 * @brief[en] Compute shader pipeline, extending Pipeline for GPU compute tasks
 * @explain[en]
 * ComputePipeline extends Pipeline and is used to manage GPU compute shader pipelines.
 * It carries the compute shader code, compile-time defines and workgroup size; the
 * backend (e.g. bgfx) executes the compute dispatch, and dispatchGroups converts an
 * element count into a group count rounded up by the workgroup size.
 */
package three.renderers.common

/**
 * @brief[zh-cn] 计算着色器管线
 * @explain[zh-cn]
 * 继承 Pipeline，包含计算着色器代码、defines 与 workgroup 尺寸，用于 GPU 计算任务。
 *
 * @brief[en] Compute shader pipeline
 * @explain[en]
 * Extends Pipeline, containing the compute shader code, defines and workgroup size for GPU compute tasks.
 */
public open class ComputePipeline <: Pipeline {
    /**
     * @brief[zh-cn] 计算着色器代码
     *
     * @brief[en] Compute shader code
     */
    public var computeShader: String

    /**
     * @brief[zh-cn] 编译期宏定义（如 "USE_FOO=1"，随着色器一起参与编译缓存键）
     *
     * @brief[en] Compile-time defines (e.g. "USE_FOO=1", part of the shader compile cache key)
     */
    public var defines: Array<String>

    /**
     * @brief[zh-cn] workgroup X 尺寸（dispatch 组数换算用，默认 64）
     *
     * @brief[en] Workgroup X size (for dispatch group conversion, default 64)
     */
    public var workgroupX: Int64

    /**
     * @brief[zh-cn] workgroup Y 尺寸（默认 1）
     *
     * @brief[en] Workgroup Y size (default 1)
     */
    public var workgroupY: Int64

    /**
     * @brief[zh-cn] workgroup Z 尺寸（默认 1）
     *
     * @brief[en] Workgroup Z size (default 1)
     */
    public var workgroupZ: Int64

    /**
     * @brief[zh-cn] 构造默认计算管线
     *
     * @brief[en] Constructs a default compute pipeline
     */
    public init() {
        super()
        this.computeShader = ""
        this.defines = Array<String>()
        this.workgroupX = 64
        this.workgroupY = 1
        this.workgroupZ = 1
    }

    /**
     * @brief[zh-cn] 设置计算着色器源码与编译宏
     * @param[zh-cn] code 计算着色器源码
     * defines 编译宏数组，默认空
     *
     * @brief[en] Sets the compute shader source and compile defines
     * @param[en] code Compute shader source
     * defines Compile define array, default empty
     */
    public func setShader(code: String, defines!: Array<String> = Array<String>()): Unit {
        this.computeShader = code
        this.defines = defines
    }

    /**
     * @brief[zh-cn] 按 workgroup 尺寸把元素数换算为 dispatch 组数（向上取整）
     * @param[zh-cn] count 待处理元素总数
     * @return[zh-cn] (组数 X, 组数 Y, 组数 Z)，各分量至少为 1
     *
     * @brief[en] Converts an element count into dispatch group counts (rounded up by the workgroup size)
     * @explain[en] The element count is laid out along X; Y/Z group counts stay 1.
     * @param[en] count Total number of elements
     * @return[en] (groups X, groups Y, groups Z), each at least 1
     */
    public func dispatchGroups(count: Int64): (Int64, Int64, Int64) {
        let wgX = max(1, this.workgroupX)
        let total = max(0, count)
        let groupsX = max(1, (total + wgX - 1) / wgX)
        return (groupsX, 1, 1)
    }
}
