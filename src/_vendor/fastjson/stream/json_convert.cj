/*
 * Copyright (c) Huawei Technologies Co., Ltd. 2025. All rights reserved.
 * This source file is part of the Cangjie project, licensed under Apache-2.0 
 * with Runtime Library Exception.
 *
 * See https://cangjie-lang.cn/pages/LICENSE for license information.
 */
 
protected package three._vendor.fastjson.stream


// NOTE(wasm): cjc wasm 后端对「顶层 let + 大数组字面量」生成的初始化函数会产出
// 非法的 i32.load8_u(i64 地址)，WebAssembly.compile 直接拒绝。改为由普通函数
// 通过字符串转换构造，避开该 codegen 缺陷（语义与内容完全一致）。
let digits100: Array<Byte> = buildDigits100(
    "00010203040506070809" +
    "10111213141516171819" +
    "20212223242526272829" +
    "30313233343536373839" +
    "40414243444546474849" +
    "50515253545556575859" +
    "60616263646566676869" +
    "70717273747576777879" +
    "80818283848586878889" +
    "90919293949596979899")

func buildDigits100(s: String): Array<Byte> {
    return s.toArray()
}

@OverflowWrapping
func uitoalen(num: UInt64): Int64 {
    var p: UInt64 = 10
    for (i in 1..19) {
        if(num < p){
            return i
        }
        p = p * UInt64(10)
    }
    if (num >= 10000000000000000000) {
        return 20
    }
    return 19
}

@OverflowWrapping
func uitoa(num: UInt64, arr: Array<Byte>): Int64 {
    // inside make sure arr.size > len
    let len = uitoalen(num)
    var next = len - 1
    var value = num
    var i = 0
    while (value >= 100) {
        i = Int64((value % 100) * 2)
        value = value / 100
        arr[next] = digits100[i + 1]
        arr[next - 1] = digits100[i]
        next = next - 2
    }
    if (value < 10) {
        arr[next] = b'0' + UInt8(value)
    } else {
        i = Int64(value * 2)
        arr[next] = digits100[i + 1]
        arr[next - 1] = digits100[i]
    }
    return len
}

