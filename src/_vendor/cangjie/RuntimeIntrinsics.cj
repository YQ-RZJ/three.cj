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
 * @file[zh-cn] Cangjie 运行时内部导出桥（libcangjie-runtime 栈查询）
 * @brief[zh-cn] 承载 CJ_CJThreadStackSizeGet / CJ_CJThreadStackReversedGet 的 foreign 声明与包装
 * @explain[zh-cn] 这两个符号是 Cangjie 运行时内部导出（libcangjie-runtime），仅用于读取当前
 *                线程栈的配置大小与保留区（不读取当前 SP，运行时未导出该能力）。
 *                收敛到 src/_vendor/，业务包（LuaCallback.cj）只调包装函数。
 *
 * @file[en] Cangjie runtime intrinsic bridge (libcangjie-runtime stack queries)
 * @brief[en] Holds the foreign declarations and wrappers for CJ_CJThreadStackSizeGet / CJ_CJThreadStackReversedGet
 * @explain[en] These two symbols are internal exports of the Cangjie runtime (libcangjie-runtime) used
 *                only to read the current thread's configured stack size and reserved area (current SP
 *                is not exported). They are consolidated under src/_vendor/; the business
 *                file (LuaCallback.cj) only calls the wrappers.
 *
 * @package three._vendor.cangjie
 */
protected package three._vendor.cangjie

/**
 * @brief[zh-cn] 运行时内部导出：读取当前线程栈配置大小（字节）
 * @return[zh-cn] 栈大小（字节）
 *
 * @brief[en] Runtime internal export: reads the configured current-thread stack size in bytes
 * @return[en] Stack size in bytes
 */
foreign func CJ_CJThreadStackSizeGet(): Int64

/**
 * @brief[zh-cn] 运行时内部导出：读取当前线程栈的保留区大小（字节）
 * @return[zh-cn] 保留区大小（字节）
 *
 * @brief[en] Runtime internal export: reads the reserved-area size of the current-thread stack in bytes
 * @return[en] Reserved-area size in bytes
 */
foreign func CJ_CJThreadStackReversedGet(): Int64

/**
 * @brief[zh-cn] 读取当前线程栈配置大小（调用运行时内部导出）
 * @return[zh-cn] 栈大小（字节）
 *
 * @brief[en] Reads the configured current-thread stack size (calls the runtime internal export)
 * @return[en] Stack size in bytes
 */
public func cjThreadStackSizeGet_cj(): Int64 {
    unsafe {
        CJ_CJThreadStackSizeGet()
    }
}

/**
 * @brief[zh-cn] 读取当前线程栈保留区大小（调用运行时内部导出）
 * @return[zh-cn] 保留区大小（字节）
 *
 * @brief[en] Reads the reserved-area size of the current-thread stack (calls the runtime internal export)
 * @return[en] Reserved-area size in bytes
 */
public func cjThreadStackReversedGet_cj(): Int64 {
    unsafe {
        CJ_CJThreadStackReversedGet()
    }
}
