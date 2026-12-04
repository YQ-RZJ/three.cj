/**
 * @file httpclient4cj CFFI 函数声明
 * @brief tlsbridge C API 的所有 foreign 函数声明
 * @note 错误处理通过 ExceptionDataS 结构体传递，C 层填充错误信息。
 * @note 本文件的签名必须与 three.cj-cxx-hub/tlsbridge 下 C 源的实际实现逐参数一致；
 *       历史上曾因缺少 `server` 参数导致 ExceptionClear 解引用野指针（SIGSEGV）。
 */
protected package three._vendor.httpclient4cj.tls

// =============================================================================
// 初始化与生命周期
// =============================================================================

foreign func CJ_TLS_DYN_SslInit(): Unit

foreign func CJ_TLS_DYN_CreateContext(server: Int32, keylogCallback: CPointer<Unit>,
    exception: CPointer<ExceptionDataS>): CPointer<Unit>
foreign func CJ_TLS_DYN_FreeContext(ctx: CPointer<Unit>): Unit

foreign func CJ_TLS_DYN_CreateSsl(ctx: CPointer<Unit>, server: Int32,
    exception: CPointer<ExceptionDataS>): CPointer<Unit>
foreign func CJ_TLS_DYN_FreeSsl(ssl: CPointer<Unit>): Unit

// =============================================================================
// TLS 握手与 I/O（stateless BIO：每次调用显式传入密文输入/输出缓冲）
// =============================================================================

foreign func CJ_TLS_DYN_SslHandshake(ssl: CPointer<Unit>, rawInput: CPointer<Byte>,
    rawInputSize: Int64, rawInputLast: Int32, rawOutput: CPointer<Byte>,
    rawOutputSize: Int64, rawBytesConsumed: CPointer<Int64>,
    rawBytesProduced: CPointer<Int64>, exception: CPointer<ExceptionDataS>): Int32

foreign func CJ_TLS_DYN_SslRead(ssl: CPointer<Unit>, dataBuffer: CPointer<Byte>,
    dataBufferSize: Int32, rawInput: CPointer<Byte>, rawInputSize: Int64,
    rawInputLast: Int32, rawOutput: CPointer<Byte>, rawOutputSize: Int64,
    dataBytesRead: CPointer<Int64>, rawBytesConsumed: CPointer<Int64>,
    rawBytesProduced: CPointer<Int64>, exception: CPointer<ExceptionDataS>): Int32

foreign func CJ_TLS_DYN_SslWrite(ssl: CPointer<Unit>, dataBuffer: CPointer<Byte>,
    dataBufferSize: Int32, rawInput: CPointer<Byte>, rawInputSize: Int64,
    rawInputLast: Int32, rawOutput: CPointer<Byte>, rawOutputSize: Int64,
    dataBytesWritten: CPointer<Int64>, rawBytesConsumed: CPointer<Int64>,
    rawBytesProduced: CPointer<Int64>, exception: CPointer<ExceptionDataS>): Int32

foreign func CJ_TLS_DYN_SslShutdown(ssl: CPointer<Unit>, rawInput: CPointer<Byte>,
    rawInputSize: Int64, rawInputLast: Int32, rawOutput: CPointer<Byte>,
    rawOutputSize: Int64, rawBytesConsumed: CPointer<Int64>,
    rawBytesProduced: CPointer<Int64>, exception: CPointer<ExceptionDataS>): Int32

// =============================================================================
// TLS 配置（注意：多数配置函数作用于 SSL_CTX，而不是 SSL）
// =============================================================================

foreign func CJ_TLS_DYN_SetHostName(ssl: CPointer<Unit>, hostname: CString,
    exception: CPointer<ExceptionDataS>): Int32
foreign func CJ_TLS_DYN_SetHostNameForVerify(ssl: CPointer<Unit>, hostname: CString): Int32

foreign func CJ_TLS_DYN_SetClientAlpnProtocols(ctx: CPointer<Unit>,
    protocols: CPointer<Byte>, protocolsLen: Int32): Int32

foreign func CJ_TLS_DYN_SetTrustAll(ctx: CPointer<Unit>): Int32
foreign func CJ_TLS_DYN_SetClientVerifyMode(ctx: CPointer<Unit>, required: Int32,
    verify: Int32): Int32

foreign func CJ_TLS_DYN_SetCipherList(ctx: CPointer<Unit>, ciphers: CString): Int32
foreign func CJ_TLS_DYN_SetCipherSuites(ctx: CPointer<Unit>, ciphers: CString): Int32

foreign func CJ_TLS_DYN_GetVersion(ssl: CPointer<Unit>): CString
foreign func CJ_TLS_DYN_SetProtoVersions(ctx: CPointer<Unit>, minVer: Int32,
    maxVer: Int32): Int32
foreign func CJ_TLS_DYN_Add_CA(ctx: CPointer<Unit>, caCert: CPointer<Byte>, length: Int64,
    exception: CPointer<ExceptionDataS>): Int32
foreign func CJ_TLS_DYN_SetSecurityLevel(ctx: CPointer<Unit>, level: Int32): Int32

// =============================================================================
// BIO 桥接
// =============================================================================

foreign func CJ_TLS_BIO_GetMethod(exception: CPointer<ExceptionDataS>): CPointer<Unit>

foreign func CJ_TLS_BIO_Map(bio: CPointer<Unit>, pointer: CPointer<Byte>, length: Int64,
    eof: Int32, exception: CPointer<ExceptionDataS>): Int32
foreign func CJ_TLS_BIO_Unmap(bio: CPointer<Unit>, eof: Int32,
    exception: CPointer<ExceptionDataS>): Int32

// =============================================================================
// 错误处理
// =============================================================================

foreign func ExceptionClear(exception: CPointer<ExceptionDataS>): Unit
foreign func HandleError(exception: CPointer<ExceptionDataS>, fallback: CString): Unit
foreign func HandleAlertError(exception: CPointer<ExceptionDataS>, description: CString,
    `type`: CString): Unit

// =============================================================================
// 会话管理
// =============================================================================

foreign func InitBioWithPem(pem: CPointer<Byte>, length: Int64,
    exception: CPointer<ExceptionDataS>): CPointer<Unit>
