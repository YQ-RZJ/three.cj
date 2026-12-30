/**
 * @file[zh-cn] SnapshotBuffer 的 WASI 实现
 * @brief[zh-cn] wasm32-wasi 下的快照缓冲（与 SnapshotBuffer.cj 同公开面）
 * @explain[zh-cn] 公开类型与 SnapshotBuffer.cj 的同名类一致（方法签名、语义逐项对齐），
 *                内部用私有条目类存放快照（避开 wasm 后端对元组集合的依赖）。
 *
 * @file[en] WASI implementation of SnapshotBuffer
 * @brief[en] Snapshot buffer for wasm32-wasi (same public surface as SnapshotBuffer.cj)
 * @explain[en] Exposes the same-named class with identical signatures and semantics to
 *                SnapshotBuffer.cj, storing snapshots in a private entry class internally.
 *
 * @package three.network.sync
 */
package three.network.sync

import std.collection.ArrayList

/**
 * @brief[zh-cn] 单条快照记录（时间戳 + 状态向量）
 *
 * @brief[en] Single snapshot entry (timestamp + state vector)
 */
private class WasmSnapshotEntry {
    let timeMs: Float64
    let values: Array<Float32>

    init(timeMs: Float64, values: Array<Float32>) {
        this.timeMs = timeMs
        this.values = values
    }
}

/**
 * @brief[zh-cn] 快照缓冲（时间序列 + 线性插值）
 * @explain[zh-cn] 纯数据结构，无线程同步（约定主循环单线程访问；
 * 网络线程收到的快照由用户转投主循环后再调用）。
 *
 * @brief[en] Snapshot buffer (time series + linear interpolation)
 * @explain[en] Pure data structure with no internal synchronization (intended for
 * single-thread main-loop access; forward snapshots received on network threads to the
 * main loop before calling).
 */
@When[os == "WASI"]
public class SnapshotBuffer {
    private let _historyMs: Float64
    private let _snaps: ArrayList<WasmSnapshotEntry>
    private var _componentCount: Int64

    /**
     * @brief[zh-cn] 构造快照缓冲
     * @param[zh-cn] historyMs 历史保留时长（毫秒，默认 1000）
     *
     * @brief[en] Constructs a snapshot buffer
     * @param[en] historyMs History retention in ms (default 1000)
     */
    public init(historyMs!: Float64 = 1000.0) {
        this._historyMs = historyMs
        this._snaps = ArrayList<WasmSnapshotEntry>()
        this._componentCount = 0
    }

    /**
     * @brief[zh-cn] 当前快照数量
     *
     * @brief[en] Current snapshot count
     */
    public prop count: Int64 {
        get() {
            return this._snaps.size
        }
    }

    /**
     * @brief[zh-cn] 追加快照
     * @param[zh-cn] timeMs 服务器时间戳（毫秒，须不小于上一快照时间）
     * values 状态向量（长度须与既有快照一致）
     *
     * @brief[en] Appends a snapshot
     * @param[en] timeMs Server timestamp in ms (must be ≥ the previous snapshot time)
     * values State vector (length must match existing snapshots)
     */
    public func addSnapshot(timeMs: Float64, values: Array<Float32>): Unit {
        if (this._snaps.size > 0) {
            let last = this._snaps[this._snaps.size - 1]
            if (timeMs < last.timeMs) {
                return
            }
        }
        if (this._componentCount == 0) {
            this._componentCount = Int64(values.size)
        } else if (Int64(values.size) != this._componentCount) {
            return
        }
        let copy = Array<Float32>(values.size, { i => values[i] })
        if (this._snaps.size > 0) {
            let last = this._snaps[this._snaps.size - 1]
            if (timeMs == last.timeMs) {
                this._snaps[this._snaps.size - 1] = WasmSnapshotEntry(timeMs, copy)
                return
            }
        }
        this._snaps.add(WasmSnapshotEntry(timeMs, copy))
        this._trim()
    }

    /**
     * @brief[zh-cn] 在相邻快照间线性插值采样
     * @param[zh-cn] timeMs 采样时刻（毫秒；建议 = 服务器时间 - 插值延迟）
     * out 输出向量（长度须等于快照分量数，结果写入此数组）
     * @return[zh-cn] 采样成功返回 true；快照不足/时刻越界/长度不符返回 false
     *
     * @brief[en] Linearly interpolates between adjacent snapshots
     * @param[en] timeMs Sample time in ms (recommended: server time - interpolation delay)
     * out Output vector (length must equal the snapshot component count)
     * @return[en] True on success; false when snapshots are insufficient, the time is out
     * of range, or the length mismatches
     */
    public func sample(timeMs: Float64, out: Array<Float32>): Bool {
        if (this._snaps.size < 2 || Int64(out.size) != this._componentCount) {
            return false
        }
        let oldest = this._snaps[0]
        let newest = this._snaps[this._snaps.size - 1]
        if (timeMs < oldest.timeMs || timeMs > newest.timeMs) {
            return false
        }
        var i = this._snaps.size - 2
        while (i >= 0) {
            let s0 = this._snaps[i]
            let s1 = this._snaps[i + 1]
            if (timeMs >= s0.timeMs) {
                let span = s1.timeMs - s0.timeMs
                let alpha = if (span > 0.0) { (timeMs - s0.timeMs) / span } else { 0.0 }
                for (c in 0..this._componentCount) {
                    let a = Float64(s0.values[c])
                    let b = Float64(s1.values[c])
                    out[c] = Float32(a + (b - a) * alpha)
                }
                return true
            }
            i -= 1
        }
        return false
    }

    /**
     * @brief[zh-cn] 最早快照时间（毫秒；无快照返回 None）
     *
     * @brief[en] Oldest snapshot time in ms (None when empty)
     */
    public prop oldestTimeMs: Option<Float64> {
        get() {
            if (this._snaps.size == 0) {
                return None<Float64>
            }
            return Some(this._snaps[0].timeMs)
        }
    }

    /**
     * @brief[zh-cn] 最晚快照时间（毫秒；无快照返回 None）
     *
     * @brief[en] Newest snapshot time in ms (None when empty)
     */
    public prop newestTimeMs: Option<Float64> {
        get() {
            if (this._snaps.size == 0) {
                return None<Float64>
            }
            return Some(this._snaps[this._snaps.size - 1].timeMs)
        }
    }

    /**
     * @brief[zh-cn] 每快照分量数（无快照时为 0）
     *
     * @brief[en] Component count per snapshot (0 when empty)
     */
    public prop components: Int64 {
        get() {
            return this._componentCount
        }
    }

    /**
     * @brief[zh-cn] 清空全部快照
     *
     * @brief[en] Clears all snapshots
     */
    public func clear(): Unit {
        this._snaps.clear()
        this._componentCount = 0
    }

    private func _trim(): Unit {
        if (this._snaps.size < 2) {
            return
        }
        let newestTime = this._snaps[this._snaps.size - 1].timeMs
        let cutoff = newestTime - this._historyMs
        var removeCount: Int64 = 0
        while (removeCount + 2 < this._snaps.size && this._snaps[removeCount + 1].timeMs < cutoff) {
            removeCount += 1
        }
        for (_ in 0..removeCount) {
            this._snaps.remove(at: 0)
        }
    }
}
