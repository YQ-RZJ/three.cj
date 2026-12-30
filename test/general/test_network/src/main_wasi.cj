/**
 * @file main_wasi.cj
 * @brief test_network 的 wasm32-wasi 入口（HTTP / WebSocket 宿主桥）
 *
 * 浏览器 / WASI 没有原始 TCP、UDP socket，也没有 TcpServerSocket 可用来起本地
 * 对端服务；引擎在 WASI 下把 HTTP 与 TCP 客户端分别映射到宿主桥
 * （three_web_http_request / three_web_ws_*，见 NetworkHttpWeb.cj、
 * SocketClientWeb.cj、ConnectionWeb.cj）。对应地，本入口：
 *   - 对端服务由外部测试服务提供（wasm_server.py：HTTP 18766 + WebSocket echo 8765，
 *     上级 three.cj 目录的 run_general_tests_wasm.py 会在运行本项目前自动启停）；
 *   - connect()/read() 为非阻塞语义，这里用轮询等待代替原生的阻塞读写；
 *   - SocketUdp 与 ReliableChannel（基于 std.net.UdpSocket）在 WASI 无原始 UDP，
 *     显式打印 SKIP（原生运行仍完整覆盖）；
 *   - 纯逻辑用例（PacketCodec / Lockstep / SnapshotBuffer）与平台一致，直接复用。
 *
 * 本文件只在 `--target wasm32-wasi` 下参与编译；原生入口见 main.cj。
 */

package threeNetworkTest

import std.core.*
import std.time.*
import three.network.http.*
import three.network.socket.*

// =============================================================================
// 外部对端服务地址（与 wasm_server.py 保持一致）
// =============================================================================

/** HTTP 测试服务基地址 */
let WASI_HTTP_BASE: String = "http://127.0.0.1:18766"

/** WebSocket echo 服务地址 */
let WASI_ECHO_HOST: String = "127.0.0.1"
let WASI_ECHO_PORT: UInt16 = 8765

/** 期望的 HTTP 响应体（与 wasm_server.py 的固定响应一致） */
let WASI_HTTP_BODY: String = "{\"ok\":true,\"echo\":\"from_three_http\"}"

/** 轮询上限（帧/次数 * 20ms） */
let WASI_POLL_LIMIT: Int64 = 500

// =============================================================================
// WASI 专用断言计数（main.cj 的 check 为文件私有，避免命名冲突）
// =============================================================================

private var _wPass: Int64 = 0
private var _wFail: Int64 = 0

private func wcheck(name: String, cond: Bool): Unit {
    if (cond) {
        _wPass += 1
        println("  [PASS] ${name}")
    } else {
        _wFail += 1
        println("  [FAIL] ${name}")
    }
}

private func wcheckStr(name: String, got: String, expected: String): Unit {
    wcheck(name, got == expected)
}

// =============================================================================
// wasm 宿主协议导出：three_host_malloc / three_host_free
// =============================================================================

/**
 * @brief[zh-cn] 宿主分配器（HTTP 桥把响应缓冲分配在 guest 堆上，由 three_web_free 释放）
 */
@When[os == "WASI"]
@C
public func three_host_malloc(size: UInt32): CPointer<UInt8> {
    return unsafe { LibC.malloc<UInt8>(count: Int64(size)) }
}

@When[os == "WASI"]
@C
public func three_host_free(ptr: CPointer<UInt8>): Unit {
    unsafe { LibC.free(ptr) }
}

// =============================================================================
// 轮询辅助
// =============================================================================

/// 轮询等待 WebSocket 握手完成（isConnected 会顺带派发 onOpen）
private func waitConnected(sock: SocketClient): Bool {
    var waited: Int64 = 0
    while (waited < WASI_POLL_LIMIT) {
        if (sock.isConnected) {
            return true
        }
        sleep(Duration.millisecond * 20)
        waited += 1
    }
    return sock.isConnected
}

/// 轮询读取文本，直到拿到数据或超时
private func pollReadString(sock: SocketClient): String {
    var waited: Int64 = 0
    while (waited < WASI_POLL_LIMIT) {
        let text = sock.readString()
        if (text.size > 0) {
            return text
        }
        sleep(Duration.millisecond * 20)
        waited += 1
    }
    return ""
}

// =============================================================================
// 测试入口（WASI）
// =============================================================================

@When[os == "WASI"]
main(): Int64 {
    println("=== three.network（WASI：HTTP / WebSocket 宿主桥）回归 ===\n")

    // ================= [1] HTTP GET =================
    println("[1] HTTP GET")
    let resp = NetworkHttp.get("${WASI_HTTP_BASE}/test")
    wcheck("GET 状态码 200", resp.code == 200)
    wcheck("GET isSuccess", resp.isSuccess)
    wcheckStr("GET 响应体", resp.bodyString(), WASI_HTTP_BODY)
    println("")

    // ================= [2] HTTP POST =================
    println("[2] HTTP POST JSON")
    let resp2 = NetworkHttp.post("${WASI_HTTP_BASE}/submit", json: "{\"id\": 42}")
    wcheck("POST 状态码 200", resp2.code == 200)
    wcheck("POST 响应含 ok", resp2.bodyString().contains("ok"))
    println("")

    // ================= [3] HTTP 异步回调 =================
    println("[3] HTTP 异步 enqueue")
    let client = HttpClient(connectTimeoutMs: 3000, readTimeoutMs: 5000)
    let req = HttpRequest.post("${WASI_HTTP_BASE}/async", json: "{}")
    let asyncState = HttpAsyncState()
    client.enqueue(req,
        { r =>
            asyncState.ok = r.isSuccess
            asyncState.body = r.bodyString()
        },
        { e =>
            println("    [async] failure: ${e}")
        })
    // WASI 宿主没有事件循环，enqueue 同步执行并立即回调
    wcheck("异步回调成功", asyncState.ok)
    wcheckStr("异步响应体", asyncState.body, WASI_HTTP_BODY)
    let _ = client.release()
    println("")

    // ================= [4] HTTP 头部与请求构建 =================
    println("[4] HTTP 请求构建（头部 + PUT）")
    let req4 = HttpRequest.put("${WASI_HTTP_BASE}/put",
        body: Some("{\"a\":1}"),
        headers: [("X-Custom", "hello")])
    wcheck("PUT 请求头部", req4.headers.size == 1 && req4.headers[0][0] == "X-Custom")
    wcheck("PUT 请求方法", req4.method == "PUT")
    let resp4 = NetworkHttp.execute(req4)
    wcheck("PUT 状态码 200", resp4.code == 200)
    println("")

    // ================= [5] Socket TCP echo（WebSocket 桥） =================
    println("[5] SocketClient 回环 echo（WebSocket 宿主桥）")
    let sock = SocketClient(WASI_ECHO_HOST, WASI_ECHO_PORT)
    wcheck("连接发起成功", sock.connect())
    wcheck("连接已打开（isConnected）", waitConnected(sock))
    wcheck("writeString 发送成功", sock.writeString("ping"))
    let echo = pollReadString(sock)
    wcheckStr("echo 回显", echo, "ping")
    let _ = sock.release()
    println("")

    // ================= [6] Socket 事件回调 =================
    println("[6] Socket 事件回调 ISocketListener")
    let sock2 = SocketClient(WASI_ECHO_HOST, WASI_ECHO_PORT)
    let listener = TestListener()
    sock2.listener = Some(listener)
    sock2.connect()
    // 浏览器语义下 onOpen 随轮询派发：用 read()（无数据时返回 0）驱动状态轮询
    let probeBuf = Array<UInt8>(64, repeat: 0u8)
    var waited: Int64 = 0
    while (!listener.opened && waited < WASI_POLL_LIMIT) {
        let _ = sock2.read(probeBuf)
        if (!listener.opened) {
            sleep(Duration.millisecond * 20)
            waited += 1
        }
    }
    wcheck("onOpen 触发", listener.opened)
    wcheck("writeString 发送成功", sock2.writeString("event-test"))
    let data = pollReadString(sock2)
    wcheck("onMessage 触发", listener.messages >= 1)
    wcheckStr("onMessage 数据", data, "event-test")
    let _ = sock2.release()
    wcheck("onClose 触发", listener.closed)
    println("")

    // ================= [7] UDP（WASI 不可用，显式跳过） =================
    println("[7] UDP 本机收发")
    println("  [SKIP] SocketUdp 基于 std.net.UdpSocket：浏览器 / WASI 无原始 UDP，原生运行覆盖")
    println("")

    // ================= [S] Lockstep + SnapshotBuffer =================
    println("[S] three.network.sync（Lockstep/SnapshotBuffer）")
    test_lockstep_advance()
    test_lockstep_timeout()
    test_snapshot_buffer()
    println("")

    // ================= [P] PacketCodec + ReliableChannel =================
    println("[P] three.network.protocol / transport")
    test_packet_codec()
    println("[P2] ReliableChannel 本机回环")
    println("  [SKIP] ReliableChannel 基于 std.net.UdpSocket：浏览器 / WASI 无原始 UDP，原生运行覆盖")
    println("")

    // ========== 结果汇总 ==========
    let totalPass = _wPass + syncPassCount() + protoPassCount()
    let totalFail = _wFail + syncFailCount() + protoFailCount()
    println("=== 测试结果 ===")
    println("  PASS: ${totalPass}")
    println("  FAIL: ${totalFail}")
    let allPass = totalFail == 0
    if (allPass) {
        println("  == 全部通过 ==")
    } else {
        println("  == 存在失败用例 ==")
    }
    return if (allPass) { 0 } else { 1 }
}
