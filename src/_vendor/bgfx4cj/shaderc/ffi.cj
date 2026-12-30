/**
 * @file shaderc CFFI 函数声明
 * @brief shaderc C API 的所有 foreign 函数声明
 * @explain 本文件包含 shaderc shader 编译器的 CFFI 绑定。
 *         核心函数 sc_compile 从内存编译 shader 源码，输出 bgfx 二进制 shader。
 * @note 所有输出内存由 API 分配，调用方通过 sc_result_free 释放。
 * @link libs/libshaderc_capi.a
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
foreign func sc_compile(
    _varying_def: CPointer<Unit>,
    _varying_size: UInt32,
    _shader_source: CPointer<Unit>,
    _shader_size: UInt32,
    _options: CPointer<ScOptions>,
    _out_result: CPointer<ScResult>
): Int32

/**
 * @brief 释放 sc_compile 的结果内存
 * @param _result sc_compile 返回的结果指针
 */
foreign func sc_result_free(_result: CPointer<ScResult>): Unit

/**
 * @brief 获取支持的 profile 列表
 * @param _count profile 数量输出指针
 * @return profile 名称字符串数组指针
 */
foreign func sc_get_profiles(_count: CPointer<UInt32>): CPointer<CPointer<UInt8>>

/**
 * @brief 获取版本号
 * @param _major 主版本号输出指针
 * @param _minor 次版本号输出指针
 */
foreign func sc_version(_major: CPointer<Int32>, _minor: CPointer<Int32>): Unit

// =============================================================================
// Async API（仅 WASI：cxx-hub 的 wasm 分叉以后台 pthread 执行编译任务；
// native 预编译库 libshaderc_capi.a 不含这些符号，故用 @When 门控避免链接失败）
// =============================================================================

/**
 * @brief[zh-cn] 提交异步编译任务（输入会被深拷贝，调用返回后可立即释放原缓冲）
 * @param[zh-cn] _varying_def varying.def.sc 内容指针（可为 NULL）
 * @param[zh-cn] _varying_size varying 数据大小（字节）
 * @param[zh-cn] _shader_source shader 源码指针
 * @param[zh-cn] _shader_size shader 源码大小（字节）
 * @param[zh-cn] _options 编译选项指针（必须非 NULL）
 * @return[zh-cn] 任务句柄；参数无效返回 NULL
 *
 * @brief[en] Submits an async compile job (inputs are deep-copied; caller may free buffers on return)
 * @param[en] _varying_def varying.def.sc data pointer (may be NULL)
 * @param[en] _varying_size varying data size in bytes
 * @param[en] _shader_source shader source pointer
 * @param[en] _shader_size shader source size in bytes
 * @param[en] _options compile options pointer (must be non-NULL)
 * @return[en] Job handle; NULL when arguments are invalid
 */
@When[os == "WASI"]
foreign func sc_compile_async(
    _varying_def: CPointer<Unit>,
    _varying_size: UInt32,
    _shader_source: CPointer<Unit>,
    _shader_size: UInt32,
    _options: CPointer<ScOptions>
): CPointer<Unit>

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
foreign func sc_job_wait(_job: CPointer<Unit>): Int32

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
foreign func sc_job_take_result(_job: CPointer<Unit>, _out_result: CPointer<ScResult>): Unit

/**
 * @brief[zh-cn] 释放任务句柄及其结果（不转移结果时使用）
 * @param[zh-cn] _job 任务句柄
 *
 * @brief[en] Frees a job handle and its result (used when the result is not taken)
 * @param[en] _job Job handle
 */
@When[os == "WASI"]
foreign func sc_job_free(_job: CPointer<Unit>): Unit
