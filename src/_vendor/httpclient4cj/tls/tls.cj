/**
 * @file httpclient4cj TLS 安全包装
 * @brief tlsbridge C API 的仓颉安全包装类
 * @explain 本文件提供 TlsSocket、TlsClientConfig 等安全包装类，
 *         封装了 tlsbridge C 层 API，提供与 stdx.net.tls 兼容的接口。
 * @note tlsbridge 采用 stateless BIO：每次调用显式传入密文输入/输出缓冲，
 *       由本包装负责与 TcpSocket 之间的搬运与重试。
 */
protected package three._vendor.httpclient4cj.tls

import std.net.TcpSocket
import std.collection.*

/** 单次 TLS 调用使用的密文缓冲大小（字节）。 */
private let TLS_IO_BUFFER: Int64 = 32 * 1024
/** 单次读/写/握手的最多重试次数，防止状态机异常时死循环。 */
private let TLS_IO_RETRY_LIMIT: Int64 = 256

// =============================================================================
// TLS 客户端配置
// =============================================================================

/**
 * @brief TLS 客户端配置
 */
public class TlsClientConfig {
    public var verifyMode: CertificateVerifyMode = CertificateVerifyMode.TrustAll
    public var supportedAlpnProtocols: Array<String> = Array<String>()
    public var serverName: String = ""
    public var cipherList: String = ""
    public var minProtocolVersion: Int32 = 0
    public var maxProtocolVersion: Int32 = 0
    public var securityLevel: Int32 = 1

    public init() {}
}

// =============================================================================
// TLS Socket
// =============================================================================

/**
 * @brief TLS Socket 包装类
 * @explain 包装 TCP Socket 并在其上建立 TLS 加密层。
 *         提供与 stdx.net.tls.TlsSocket 兼容的接口。
 */
public class TlsSocket {
    private let tcpSocket: TcpSocket
    private var sslCtx: CPointer<Unit>
    private var ssl: CPointer<Unit>
    private var closed: Bool = false
    private var _readTimeout: Option<Duration> = Option<Duration>.None
    private var _writeTimeout: Option<Duration> = Option<Duration>.None
    /** 已从 TCP 读出、尚未被 TLS 消费的密文。 */
    private var pendingInput: Array<Byte> = Array<Byte>(0, repeat: 0)

    private init(tcpSocket: TcpSocket, sslCtx: CPointer<Unit>, ssl: CPointer<Unit>) {
        this.tcpSocket = tcpSocket
        this.sslCtx = sslCtx
        this.ssl = ssl
    }

    /**
     * @brief 创建 TLS 客户端连接
     * @param tcpSocket 已连接的 TCP socket
     * @param clientConfig TLS 客户端配置
     * @return TlsSocket 创建好的 TLS socket 实例
     * @throws TlsException 如果创建 SSL 上下文或 SSL 对象失败
     */
    public static func client(tcpSocket: TcpSocket, clientConfig: TlsClientConfig): TlsSocket {
        // 进程级 OpenSSL 初始化（幂等；多线程下由 OpenSSL 内部加锁）。
        unsafe { CJ_TLS_DYN_SslInit() }

        var ex = ExceptionDataS()
        let ctx = unsafe {
            CJ_TLS_DYN_CreateContext(0, CPointer<Unit>(), inout ex)
        }
        if (ctx.isNull()) {
            unsafe { ExceptionClear(inout ex) }
            throw TlsException("Failed to create SSL context")
        }

        if (!clientConfig.cipherList.isEmpty()) {
            unsafe {
                let cstr = LibC.mallocCString(clientConfig.cipherList)
                CJ_TLS_DYN_SetCipherList(ctx, cstr)
                CJ_TLS_DYN_SetCipherSuites(ctx, cstr)
                LibC.free(cstr)
            }
        }

        if (clientConfig.supportedAlpnProtocols.size > 0) {
            let alpn = TlsSocket.buildAlpn(clientConfig.supportedAlpnProtocols)
            unsafe {
                let handle = acquireArrayRawData(alpn)
                CJ_TLS_DYN_SetClientAlpnProtocols(ctx, handle.pointer, Int32(alpn.size))
                releaseArrayRawData(handle)
            }
        }

        unsafe {
            if (clientConfig.verifyMode.value() == CertificateVerifyMode.TrustAll.value()) {
                CJ_TLS_DYN_SetTrustAll(ctx)
            } else {
                // (required=0, verify=1) → SSL_VERIFY_PEER：校验服务端证书
                CJ_TLS_DYN_SetClientVerifyMode(ctx, 0, 1)
            }
            CJ_TLS_DYN_SetSecurityLevel(ctx, clientConfig.securityLevel)
        }
        // 0/0 表示不限制协议版本（沿用 OpenSSL 默认的 TLS1.2/1.3）。
        if (clientConfig.minProtocolVersion > 0 || clientConfig.maxProtocolVersion > 0) {
            unsafe {
                CJ_TLS_DYN_SetProtoVersions(ctx, clientConfig.minProtocolVersion,
                    clientConfig.maxProtocolVersion)
            }
        }

        var ex2 = ExceptionDataS()
        let ssl = unsafe { CJ_TLS_DYN_CreateSsl(ctx, 0, inout ex2) }
        if (ssl.isNull()) {
            unsafe {
                ExceptionClear(inout ex2)
                CJ_TLS_DYN_FreeContext(ctx)
            }
            throw TlsException("Failed to create SSL object")
        }

        if (!clientConfig.serverName.isEmpty()) {
            var ex3 = ExceptionDataS()
            var ex4 = ExceptionDataS()
            unsafe {
                let cstr = LibC.mallocCString(clientConfig.serverName)
                let r1 = CJ_TLS_DYN_SetHostName(ssl, cstr, inout ex3)
                let r2 = CJ_TLS_DYN_SetHostNameForVerify(ssl, cstr)
                LibC.free(cstr)
                ExceptionClear(inout ex3)
                ExceptionClear(inout ex4)
                if (r1 != 1 || r2 != 1) {
                    CJ_TLS_DYN_FreeSsl(ssl)
                    CJ_TLS_DYN_FreeContext(ctx)
                    throw TlsException("Failed to set SNI hostname")
                }
            }
        }

        return TlsSocket(tcpSocket, ctx, ssl)
    }

    /**
     * @brief 获取底层 TCP socket
     */
    public prop socket: TcpSocket {
        get() {
            return tcpSocket
        }
    }

    /**
     * @brief 获取或设置读超时
     */
    public mut prop readTimeout: Option<Duration> {
        get() {
            return _readTimeout
        }
        set(value) {
            _readTimeout = value
            if (let Some(d) <- value) {
                tcpSocket.readTimeout = d
            }
        }
    }

    /**
     * @brief 获取或设置写超时
     */
    public mut prop writeTimeout: Option<Duration> {
        get() {
            return _writeTimeout
        }
        set(value) {
            _writeTimeout = value
            if (let Some(d) <- value) {
                tcpSocket.writeTimeout = d
            }
        }
    }

    /**
     * @brief 执行 TLS 握手
     * @throws TlsException 如果握手失败
     */
    public func handshake(): Unit {
        if (this.closed) {
            throw TlsException("Socket is closed")
        }
        var guard: Int64 = 0
        while (guard < TLS_IO_RETRY_LIMIT) {
            guard += 1
            var outBuf = Array<Byte>(TLS_IO_BUFFER, repeat: 0)
            let inBuf = if (this.pendingInput.size > 0) {
                this.pendingInput
            } else {
                Array<Byte>(1, repeat: 0)
            }
            var consumed: Int64 = 0
            var produced: Int64 = 0
            var ex = ExceptionDataS()
            var rc: Int32 = 0
            unsafe {
                let ih = acquireArrayRawData(inBuf)
                let oh = acquireArrayRawData(outBuf)
                rc = CJ_TLS_DYN_SslHandshake(this.ssl, ih.pointer,
                    Int64(this.pendingInput.size), 0, oh.pointer, TLS_IO_BUFFER,
                    inout consumed, inout produced, inout ex)
                releaseArrayRawData(oh)
                releaseArrayRawData(ih)
            }
            this.consumePending(consumed)
            this.writeRaw(outBuf, produced)
            match (TlsStatus.fromValue(rc)) {
                case TlsStatus.Ok =>
                    unsafe { ExceptionClear(inout ex) }
                    return
                case TlsStatus.Fail =>
                    unsafe { ExceptionClear(inout ex) }
                    throw TlsException("TLS handshake failed")
                case TlsStatus.Eof =>
                    unsafe { ExceptionClear(inout ex) }
                    throw TlsException("TLS handshake: unexpected EOF")
                case TlsStatus.NeedWrite =>
                    unsafe { ExceptionClear(inout ex) }
                case TlsStatus.NeedRead =>
                    unsafe { ExceptionClear(inout ex) }
                    this.fillPending()
            }
        }
        throw TlsException("TLS handshake exceeded retry limit")
    }

    /**
     * @brief 执行 TLS 握手（带超时）
     * @param timeout 超时时间
     */
    public func handshake(timeout: Duration): Unit {
        tcpSocket.readTimeout = timeout
        handshake()
    }

    /**
     * @brief 从 TLS 连接读取数据
     * @param buffer 接收数据的缓冲区
     * @return Int64 实际读取的字节数
     * @throws TlsException 如果读取失败
     */
    public func read(buffer: Array<Byte>): Int64 {
        if (this.closed) {
            throw TlsException("Socket is closed")
        }
        if (buffer.size == 0) {
            return 0
        }
        var guard: Int64 = 0
        while (guard < TLS_IO_RETRY_LIMIT) {
            guard += 1
            var outBuf = Array<Byte>(TLS_IO_BUFFER, repeat: 0)
            let inBuf = if (this.pendingInput.size > 0) {
                this.pendingInput
            } else {
                Array<Byte>(1, repeat: 0)
            }
            var dataRead: Int64 = 0
            var consumed: Int64 = 0
            var produced: Int64 = 0
            var ex = ExceptionDataS()
            var rc: Int32 = 0
            unsafe {
                let dh = acquireArrayRawData(buffer)
                let ih = acquireArrayRawData(inBuf)
                let oh = acquireArrayRawData(outBuf)
                rc = CJ_TLS_DYN_SslRead(this.ssl, dh.pointer, Int32(buffer.size),
                    ih.pointer, Int64(this.pendingInput.size), 0, oh.pointer,
                    TLS_IO_BUFFER, inout dataRead, inout consumed, inout produced, inout ex)
                releaseArrayRawData(oh)
                releaseArrayRawData(ih)
                releaseArrayRawData(dh)
            }
            this.consumePending(consumed)
            this.writeRaw(outBuf, produced)
            match (TlsStatus.fromValue(rc)) {
                case TlsStatus.Ok =>
                    unsafe { ExceptionClear(inout ex) }
                    return dataRead
                case TlsStatus.Eof =>
                    unsafe { ExceptionClear(inout ex) }
                    return 0
                case TlsStatus.Fail =>
                    unsafe { ExceptionClear(inout ex) }
                    throw TlsException("TLS read failed")
                case TlsStatus.NeedWrite =>
                    unsafe { ExceptionClear(inout ex) }
                case TlsStatus.NeedRead =>
                    unsafe { ExceptionClear(inout ex) }
                    this.fillPending()
            }
        }
        throw TlsException("TLS read exceeded retry limit")
    }

    /**
     * @brief 向 TLS 连接写入数据
     * @param buffer 要写入的数据
     * @throws TlsException 如果写入失败
     */
    public func write(buffer: Array<Byte>): Unit {
        if (this.closed) {
            throw TlsException("Socket is closed")
        }
        if (buffer.size == 0) {
            return
        }
        var offset: Int64 = 0
        var guard: Int64 = 0
        while (offset < buffer.size && guard < TLS_IO_RETRY_LIMIT) {
            guard += 1
            let chunk = buffer[offset..]
            var outBuf = Array<Byte>(TLS_IO_BUFFER, repeat: 0)
            let inBuf = if (this.pendingInput.size > 0) {
                this.pendingInput
            } else {
                Array<Byte>(1, repeat: 0)
            }
            var written: Int64 = 0
            var consumed: Int64 = 0
            var produced: Int64 = 0
            var ex = ExceptionDataS()
            var rc: Int32 = 0
            unsafe {
                let dh = acquireArrayRawData(chunk)
                let ih = acquireArrayRawData(inBuf)
                let oh = acquireArrayRawData(outBuf)
                rc = CJ_TLS_DYN_SslWrite(this.ssl, dh.pointer, Int32(chunk.size),
                    ih.pointer, Int64(this.pendingInput.size), 0, oh.pointer,
                    TLS_IO_BUFFER, inout written, inout consumed, inout produced, inout ex)
                releaseArrayRawData(oh)
                releaseArrayRawData(ih)
                releaseArrayRawData(dh)
            }
            this.consumePending(consumed)
            this.writeRaw(outBuf, produced)
            offset += written
            match (TlsStatus.fromValue(rc)) {
                case TlsStatus.Ok =>
                    unsafe { ExceptionClear(inout ex) }
                case TlsStatus.Eof =>
                    unsafe { ExceptionClear(inout ex) }
                    throw TlsException("TLS write: connection closed")
                case TlsStatus.Fail =>
                    unsafe { ExceptionClear(inout ex) }
                    throw TlsException("TLS write failed")
                case TlsStatus.NeedWrite =>
                    unsafe { ExceptionClear(inout ex) }
                case TlsStatus.NeedRead =>
                    unsafe { ExceptionClear(inout ex) }
                    this.fillPending()
            }
        }
        if (offset < buffer.size) {
            throw TlsException("TLS write exceeded retry limit")
        }
    }

    /**
     * @brief 关闭 TLS 连接
     */
    public func close(): Unit {
        if (this.closed) {
            return
        }
        this.closed = true
        try {
            var outBuf = Array<Byte>(TLS_IO_BUFFER, repeat: 0)
            var dummy = Array<Byte>(1, repeat: 0)
            var consumed: Int64 = 0
            var produced: Int64 = 0
            var ex = ExceptionDataS()
            unsafe {
                let ih = acquireArrayRawData(dummy)
                let oh = acquireArrayRawData(outBuf)
                CJ_TLS_DYN_SslShutdown(this.ssl, ih.pointer, 0, 0, oh.pointer,
                    TLS_IO_BUFFER, inout consumed, inout produced, inout ex)
                releaseArrayRawData(oh)
                releaseArrayRawData(ih)
            }
            this.writeRaw(outBuf, produced)
            unsafe { ExceptionClear(inout ex) }
        } catch (e: Exception) {
            // 关闭阶段的错误不向上抛，避免影响连接池清理。
        }
        unsafe {
            CJ_TLS_DYN_FreeSsl(this.ssl)
            CJ_TLS_DYN_FreeContext(this.sslCtx)
        }
        try {
            this.tcpSocket.close()
        } catch (e: Exception) {}
    }

    /**
     * @brief 检查 TLS 连接是否已关闭
     * @return Bool 如果已关闭返回 true
     */
    public func isClosed(): Bool {
        return this.closed
    }

    // ===== 内部 =====

    /** 把 TLS 输出的密文写回 TCP；produced ≤ 0 时忽略。 */
    private func writeRaw(buffer: Array<Byte>, produced: Int64): Unit {
        if (produced <= 0) {
            return
        }
        let count = if (produced > Int64(buffer.size)) { Int64(buffer.size) } else { produced }
        this.tcpSocket.write(buffer[0..count])
    }

    /** 丢弃已被 TLS 消费的密文前缀。 */
    private func consumePending(consumed: Int64): Unit {
        if (consumed <= 0) {
            return
        }
        if (consumed >= Int64(this.pendingInput.size)) {
            this.pendingInput = Array<Byte>(0, repeat: 0)
        } else {
            this.pendingInput = this.pendingInput[consumed..]
        }
    }

    /** 从 TCP 读取更多密文追加到 pendingInput。 */
    private func fillPending(): Unit {
        var raw = Array<Byte>(TLS_IO_BUFFER, repeat: 0)
        let n = this.tcpSocket.read(raw)
        if (n <= 0) {
            throw TlsException("TLS: connection closed")
        }
        let chunk = raw[0..n]
        if (this.pendingInput.size == 0) {
            this.pendingInput = chunk
        } else {
            let merged = ArrayList<Byte>()
            for (b in this.pendingInput) {
                merged.add(b)
            }
            for (b in chunk) {
                merged.add(b)
            }
            this.pendingInput = merged.toArray()
        }
    }

    /** 构造 ALPN 线格式：[len][proto]... */
    private static func buildAlpn(protocols: Array<String>): Array<Byte> {
        let out = ArrayList<Byte>()
        for (protocol in protocols) {
            let bytes = protocol.toArray()
            let n = if (bytes.size > 255) { 255 } else { bytes.size }
            out.add(UInt8(n))
            var i = 0
            while (i < n) {
                out.add(bytes[i])
                i += 1
            }
        }
        return out.toArray()
    }
}
