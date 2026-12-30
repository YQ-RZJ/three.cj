/**
 * @file shaderc 公共函数包装
 * @brief shaderc C API 的仓颉安全包装函数
 * @explain 本文件为每个 shaderc foreign 函数提供 _cj 后缀的公共包装。
 *         所有 foreign 调用被包裹在 unsafe 块中，以满足仓颉 FFI 要求。
 * @note sc_compile 输入为内存指针，输出通过 ScResult 结构体返回。
 *       调用方必须在使用完毕后调用 sc_result_free_cj 释放内存。
 */
protected package three._vendor.bgfx4cj.shaderc

// =============================================================================
// Core API
// =============================================================================

/**
 * @brief 从内存编译 shader
 * @param _varying_def varying.def.sc 内容指针（可为 NULL）
 * @param _varying_size varying 数据大小（字节）
 * @param _shader_source shader 源码指针
 * @param _shader_size shader 源码大小（字节）
 * @param _options 编译选项指针（必须非 NULL）
 * @param _out_result 输出结果指针
 * @return 0=成功，负数=错误码
 */
public func sc_compile_cj(
    _varying_def: CPointer<Unit>,
    _varying_size: UInt32,
    _shader_source: CPointer<Unit>,
    _shader_size: UInt32,
    _options: CPointer<ScOptions>,
    _out_result: CPointer<ScResult>
): Int32 {
    return unsafe {
        sc_compile(_varying_def, _varying_size, _shader_source, _shader_size, _options, _out_result)
    }
}

/**
 * @brief 释放 sc_compile 的结果内存
 * @param _result sc_compile 返回的结果指针
 */
public func sc_result_free_cj(_result: CPointer<ScResult>): Unit {
    unsafe {
        sc_result_free(_result)
    }
}

/**
 * @brief 获取支持的 profile 列表
 * @param _count profile 数量输出指针
 * @return profile 名称字符串数组指针
 */
public func sc_get_profiles_cj(_count: CPointer<UInt32>): CPointer<CPointer<UInt8>> {
    return unsafe {
        sc_get_profiles(_count)
    }
}

/**
 * @brief 获取版本号
 * @param _major 主版本号输出指针（可为 NULL）
 * @param _minor 次版本号输出指针（可为 NULL）
 */
public func sc_version_cj(_major: CPointer<Int32>, _minor: CPointer<Int32>): Unit {
    unsafe {
        sc_version(_major, _minor)
    }
}

// =============================================================================
// Async API（仅 WASI：native 预编译库无对应符号，这里提供同名占位包装，
// 使上层调用侧无需平台门控即可编译；上层以 _SC_NATIVE_ASYNC 门控不会在 native 走该路径）
// =============================================================================

/**
 * @brief[zh-cn] 提交异步编译任务
 * @param[zh-cn] _varying_def varying.def.sc 内容指针（可为 NULL）
 * @param[zh-cn] _varying_size varying 数据大小（字节）
 * @param[zh-cn] _shader_source shader 源码指针
 * @param[zh-cn] _shader_size shader 源码大小（字节）
 * @param[zh-cn] _options 编译选项指针（必须非 NULL）
 * @return[zh-cn] 任务句柄；参数无效返回 NULL
 *
 * @brief[en] Submits an async compile job
 * @param[en] _varying_def varying.def.sc data pointer (may be NULL)
 * @param[en] _varying_size varying data size in bytes
 * @param[en] _shader_source shader source pointer
 * @param[en] _shader_size shader source size in bytes
 * @param[en] _options compile options pointer (must be non-NULL)
 * @return[en] Job handle; NULL when arguments are invalid
 */
@When[os == "WASI"]
public func sc_compile_async_cj(
    _varying_def: CPointer<Unit>,
    _varying_size: UInt32,
    _shader_source: CPointer<Unit>,
    _shader_size: UInt32,
    _options: CPointer<ScOptions>
): CPointer<Unit> {
    return unsafe {
        sc_compile_async(_varying_def, _varying_size, _shader_source, _shader_size, _options)
    }
}

/**
 * @brief[zh-cn] 提交异步编译任务（非 WASI 占位：恒返回 NULL，表示走同步路径）
 * @param[zh-cn] _varying_def varying.def.sc 内容指针（可为 NULL）
 * @param[zh-cn] _varying_size varying 数据大小（字节）
 * @param[zh-cn] _shader_source shader 源码指针
 * @param[zh-cn] _shader_size shader 源码大小（字节）
 * @param[zh-cn] _options 编译选项指针（必须非 NULL）
 * @return[zh-cn] 恒为 NULL
 *
 * @brief[en] Submits an async compile job (non-WASI stub: always NULL, meaning sync path)
 * @param[en] _varying_def varying.def.sc data pointer (may be NULL)
 * @param[en] _varying_size varying data size in bytes
 * @param[en] _shader_source shader source pointer
 * @param[en] _shader_size shader source size in bytes
 * @param[en] _options compile options pointer (must be non-NULL)
 * @return[en] Always NULL
 */
@When[os != "WASI"]
public func sc_compile_async_cj(
    _varying_def: CPointer<Unit>,
    _varying_size: UInt32,
    _shader_source: CPointer<Unit>,
    _shader_size: UInt32,
    _options: CPointer<ScOptions>
): CPointer<Unit> {
    CPointer<Unit>()
}

/**
 * @brief[zh-cn] 等待异步编译任务完成并返回状态码
 * @param[zh-cn] _job 任务句柄
 * @return[zh-cn] 0=成功，负数=错误码
 *
 * @brief[en] Waits for an async compile job to finish and returns the status code
 * @param[en] _job Job handle
 * @return[en] 0 on success, negative on error
 */
@When[os == "WASI"]
public func sc_job_wait_cj(_job: CPointer<Unit>): Int32 {
    return unsafe {
        sc_job_wait(_job)
    }
}

/**
 * @brief[zh-cn] 等待异步编译任务完成（非 WASI 占位：恒返回 0）
 * @param[zh-cn] _job 任务句柄
 * @return[zh-cn] 恒为 0
 *
 * @brief[en] Waits for an async compile job to finish (non-WASI stub: always 0)
 * @param[en] _job Job handle
 * @return[en] Always 0
 */
@When[os != "WASI"]
public func sc_job_wait_cj(_job: CPointer<Unit>): Int32 {
    0
}

/**
 * @brief[zh-cn] 取出编译结果（转移所有权并销毁任务句柄）
 * @param[zh-cn] _job 任务句柄
 * @param[zh-cn] _out_result 结果输出指针（可为 NULL，表示丢弃结果）
 *
 * @brief[en] Takes the compile result (transfers ownership and destroys the job handle)
 * @param[en] _job Job handle
 * @param[en] _out_result Result output pointer (may be NULL to discard the result)
 */
@When[os == "WASI"]
public func sc_job_take_result_cj(_job: CPointer<Unit>, _out_result: CPointer<ScResult>): Unit {
    unsafe {
        sc_job_take_result(_job, _out_result)
    }
}

/**
 * @brief[zh-cn] 取出编译结果（非 WASI 占位：空操作）
 * @param[zh-cn] _job 任务句柄
 * @param[zh-cn] _out_result 结果输出指针
 *
 * @brief[en] Takes the compile result (non-WASI stub: no-op)
 * @param[en] _job Job handle
 * @param[en] _out_result Result output pointer
 */
@When[os != "WASI"]
public func sc_job_take_result_cj(_job: CPointer<Unit>, _out_result: CPointer<ScResult>): Unit {
}

/**
 * @brief[zh-cn] 释放任务句柄及其结果
 * @param[zh-cn] _job 任务句柄
 *
 * @brief[en] Frees a job handle and its result
 * @param[en] _job Job handle
 */
@When[os == "WASI"]
public func sc_job_free_cj(_job: CPointer<Unit>): Unit {
    unsafe {
        sc_job_free(_job)
    }
}

/**
 * @brief[zh-cn] 释放任务句柄及其结果（非 WASI 占位：空操作）
 * @param[zh-cn] _job 任务句柄
 *
 * @brief[en] Frees a job handle and its result (non-WASI stub: no-op)
 * @param[en] _job Job handle
 */
@When[os != "WASI"]
public func sc_job_free_cj(_job: CPointer<Unit>): Unit {
}
