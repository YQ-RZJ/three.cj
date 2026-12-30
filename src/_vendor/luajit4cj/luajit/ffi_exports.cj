/**
 * @file luajit4cj.luajit 公共函数包装
 * @brief Lua 5.5.1 核心 API 的仓颉安全包装函数（直接对接 lua-5.5.1 符号，无 compatibility 层）
 * @explain 本文件为引擎用到的 Lua 5.5.1 C API 提供 `_cj` 后缀包装，所有 foreign 调用包裹在
 *         unsafe 块中。Lua 5.5 中为宏或改名的 API（lua_pcallk/lua_callk、lua_compare、
 *         lua_rawlen、lua_newuserdatauv、luaL_loadfilex/loadbufferx、luaL_openselectedlibs 等）
 *         均直接调用真实 C 符号。
 * @note 每个函数对应 Lua 5.5.1（lua.h / lauxlib.h）真实函数，行为与 C API 一致。
 */
protected package three._vendor.luajit4cj.luajit

// =============================================================================
// 状态操作（State manipulation）
// =============================================================================

/**
 * @brief 创建一个新的 Lua 状态机
 * @param f 内存分配函数（传 CPointer<Unit>() 使用默认分配器）
 * @param ud 内存分配器的用户数据
 * @return 新的 lua_State 指针，失败返回空指针
 */
public func lua_newstate_cj(f: CFunc<(CPointer<Unit>, CPointer<Unit>, UIntNative, UIntNative) -> CPointer<Unit>>, ud: CPointer<Unit>): CPointer<Unit> {
    unsafe {
        // Lua 5.5 的 lua_newstate 增加 seed 参数（0 交由 Lua 内部初始化）
        lua_newstate(f, ud, 0u32)
    }
}

/**
 * @brief 销毁 Lua 状态机及其所有对象
 * @param L Lua 状态机指针
 */
public func lua_close_cj(L: CPointer<Unit>): Unit {
    unsafe {
        lua_close(L)
    }
}

// =============================================================================
// 基本栈操作（Basic stack manipulation）
// =============================================================================

/**
 * @brief 获取栈顶元素的索引
 * @param L Lua 状态机指针
 * @return 栈顶索引（栈中元素数量）
 */
public func lua_gettop_cj(L: CPointer<Unit>): Int32 {
    unsafe {
        lua_gettop(L)
    }
}

/**
 * @brief 设置栈顶（增减栈元素）
 * @param L Lua 状态机指针
 * @param idx 新栈顶索引
 */
public func lua_settop_cj(L: CPointer<Unit>, idx: Int32): Unit {
    unsafe {
        lua_settop(L, idx)
    }
}

/**
 * @brief 将指定索引的值压入栈顶
 * @param L Lua 状态机指针
 * @param idx 源索引
 */
public func lua_pushvalue_cj(L: CPointer<Unit>, idx: Int32): Unit {
    unsafe {
        lua_pushvalue(L, idx)
    }
}

/**
 * @brief 移除指定索引的元素（lua_remove 宏展开：rotate(-1) + pop(1)）
 * @param L Lua 状态机指针
 * @param idx 要移除的索引
 */
public func lua_remove_cj(L: CPointer<Unit>, idx: Int32): Unit {
    unsafe {
        lua_rotate(L, idx, -1)
        lua_settop(L, -2)
    }
}

/**
 * @brief 将栈顶元素插入到指定位置（lua_insert 宏展开：rotate(1)）
 * @param L Lua 状态机指针
 * @param idx 目标索引
 */
public func lua_insert_cj(L: CPointer<Unit>, idx: Int32): Unit {
    unsafe {
        lua_rotate(L, idx, 1)
    }
}

/**
 * @brief 将栈顶元素替换指定索引（lua_replace 宏展开：copy(-1, idx) + pop(1)）
 * @param L Lua 状态机指针
 * @param idx 目标索引
 */
public func lua_replace_cj(L: CPointer<Unit>, idx: Int32): Unit {
    unsafe {
        lua_copy(L, -1, idx)
        lua_settop(L, -2)
    }
}

/**
 * @brief 确保栈有足够空间
 * @param L Lua 状态机指针
 * @param sz 需要的额外栈空间
 * @return 成功返回 1，失败返回 0
 */
public func lua_checkstack_cj(L: CPointer<Unit>, sz: Int32): Int32 {
    unsafe {
        lua_checkstack(L, sz)
    }
}

// =============================================================================
// 栈访问函数（Access functions — stack → C）
// =============================================================================

/**
 * @brief 检查指定索引是否为字符串（或数值，数值总可转为字符串）
 * @param L Lua 状态机指针
 * @param idx 栈索引
 * @return 1 表示是字符串，0 表示不是
 */
public func lua_isstring_cj(L: CPointer<Unit>, idx: Int32): Int32 {
    unsafe {
        lua_isstring(L, idx)
    }
}

/**
 * @brief 检查指定索引是否为 userdata（含轻量 userdata）
 * @param L Lua 状态机指针
 * @param idx 栈索引
 * @return 1 表示是 userdata，0 表示不是
 */
public func lua_isuserdata_cj(L: CPointer<Unit>, idx: Int32): Int32 {
    unsafe {
        lua_isuserdata(L, idx)
    }
}

/**
 * @brief 获取指定索引元素的类型
 * @param L Lua 状态机指针
 * @param idx 栈索引
 * @return 类型码（LUA_TNIL 等）
 */
public func lua_type_cj(L: CPointer<Unit>, idx: Int32): Int32 {
    unsafe {
        lua_type(L, idx)
    }
}

/**
 * @brief 获取类型名称
 * @param L Lua 状态机指针
 * @param tp 类型码
 * @return 类型名称 C 字符串
 */
public func lua_typename_cj(L: CPointer<Unit>, tp: Int32): CString {
    unsafe {
        lua_typename(L, tp)
    }
}

/**
 * @brief 原始比较两个元素是否相等（不使用元方法）
 * @param L Lua 状态机指针
 * @param idx1 第一个索引
 * @param idx2 第二个索引
 * @return 1 相等，0 不等
 */
public func lua_rawequal_cj(L: CPointer<Unit>, idx1: Int32, idx2: Int32): Int32 {
    unsafe {
        lua_rawequal(L, idx1, idx2)
    }
}

/**
 * @brief 比较两个元素（Lua 5.5 的 lua_compare）
 * @param L Lua 状态机指针
 * @param idx1 第一个索引
 * @param idx2 第二个索引
 * @param op 比较操作（LUA_OPEQ / LUA_OPLT / LUA_OPLE）
 * @return 1 为真，0 为假
 */
public func lua_compare_cj(L: CPointer<Unit>, idx1: Int32, idx2: Int32, op: Int32): Int32 {
    unsafe {
        lua_compare(L, idx1, idx2, op)
    }
}

/**
 * @brief 将指定索引的值转为 Float64 数值（lua_tonumberx 的简化形式）
 * @param L Lua 状态机指针
 * @param idx 栈索引
 * @return 数值（非数值返回 0）
 */
public func lua_tonumber_cj(L: CPointer<Unit>, idx: Int32): Float64 {
    unsafe {
        lua_tonumberx(L, idx, CPointer<Int32>())
    }
}

/**
 * @brief 将指定索引的值转为 Int64 整数（lua_tointegerx 的简化形式）
 * @param L Lua 状态机指针
 * @param idx 栈索引
 * @return 整数值
 */
public func lua_tointeger_cj(L: CPointer<Unit>, idx: Int32): Int64 {
    unsafe {
        lua_tointegerx(L, idx, CPointer<Int32>())
    }
}

/**
 * @brief 将指定索引的值转为布尔值
 * @param L Lua 状态机指针
 * @param idx 栈索引
 * @return 0 为假，非 0 为真
 */
public func lua_toboolean_cj(L: CPointer<Unit>, idx: Int32): Int32 {
    unsafe {
        lua_toboolean(L, idx)
    }
}

/**
 * @brief 将指定索引的值转为 C 字符串
 * @param L Lua 状态机指针
 * @param idx 栈索引
 * @param len 输出字符串长度的指针（传 CPointer<UIntNative>() 则不获取长度）
 * @return C 字符串指针
 */
public func lua_tolstring_cj(L: CPointer<Unit>, idx: Int32, len: CPointer<UIntNative>): CString {
    unsafe {
        lua_tolstring(L, idx, len)
    }
}

/**
 * @brief 获取对象的长度，即 `#` 运算符的结果（Lua 5.5 的 lua_rawlen）
 * @param L Lua 状态机指针
 * @param idx 栈索引
 * @return 对象长度
 */
public func lua_objlen_cj(L: CPointer<Unit>, idx: Int32): UIntNative {
    unsafe {
        UIntNative(lua_rawlen(L, idx))
    }
}

/**
 * @brief 将指定索引的值转为 userdata 指针
 * @param L Lua 状态机指针
 * @param idx 栈索引
 * @return userdata 指针
 */
public func lua_touserdata_cj(L: CPointer<Unit>, idx: Int32): CPointer<Unit> {
    unsafe {
        lua_touserdata(L, idx)
    }
}

// =============================================================================
// 压栈函数（Push functions — C → stack）
// =============================================================================

/**
 * @brief 压入 nil
 * @param L Lua 状态机指针
 */
public func lua_pushnil_cj(L: CPointer<Unit>): Unit {
    unsafe {
        lua_pushnil(L)
    }
}

/**
 * @brief 压入 Float64 数值
 * @param L Lua 状态机指针
 * @param n 数值
 */
public func lua_pushnumber_cj(L: CPointer<Unit>, n: Float64): Unit {
    unsafe {
        lua_pushnumber(L, n)
    }
}

/**
 * @brief 压入 Int64 整数
 * @param L Lua 状态机指针
 * @param n 整数值
 */
public func lua_pushinteger_cj(L: CPointer<Unit>, n: Int64): Unit {
    unsafe {
        lua_pushinteger(L, n)
    }
}

/**
 * @brief 压入以 \\0 结尾的字符串
 * @param L Lua 状态机指针
 * @param s C 字符串指针
 */
public func lua_pushstring_cj(L: CPointer<Unit>, s: CString): Unit {
    unsafe {
        let _ = lua_pushstring(L, s)
    }
}

/**
 * @brief 创建并压入 C 闭包
 * @param L Lua 状态机指针
 * @param fn C 函数指针
 * @param n upvalue 数量
 */
public func lua_pushcclosure_cj(L: CPointer<Unit>, fn: CFunc<(CPointer<Unit>) -> Int32>, n: Int32): Unit {
    unsafe {
        lua_pushcclosure(L, fn, n)
    }
}

/**
 * @brief 压入布尔值
 * @param L Lua 状态机指针
 * @param b 0 为假，非 0 为真
 */
public func lua_pushboolean_cj(L: CPointer<Unit>, b: Int32): Unit {
    unsafe {
        lua_pushboolean(L, b)
    }
}

// =============================================================================
// Get 函数（Lua → stack）
// =============================================================================

/**
 * @brief 读取全局变量并压栈（Lua 5.5 真实函数 lua_getglobal）
 * @param L Lua 状态机指针
 * @param name 全局变量名
 * @return 值的类型
 */
public func lua_getglobal_cj(L: CPointer<Unit>, name: CString): Int32 {
    unsafe {
        lua_getglobal(L, name)
    }
}

/**
 * @brief 读取表字段并压栈
 * @param L Lua 状态机指针
 * @param idx 表索引
 * @param k 字段名
 */
public func lua_getfield_cj(L: CPointer<Unit>, idx: Int32, k: CString): Unit {
    unsafe {
        let _ = lua_getfield(L, idx, k)
    }
}

/**
 * @brief 原始读取表字段并压栈（不使用元方法）
 * @param L Lua 状态机指针
 * @param idx 表索引
 */
public func lua_rawget_cj(L: CPointer<Unit>, idx: Int32): Unit {
    unsafe {
        let _ = lua_rawget(L, idx)
    }
}

/**
 * @brief 原始读取整数键并压栈
 * @param L Lua 状态机指针
 * @param idx 表索引
 * @param n 整数键（lua_Integer）
 */
public func lua_rawgeti_cj(L: CPointer<Unit>, idx: Int32, n: Int32): Unit {
    unsafe {
        let _ = lua_rawgeti(L, idx, Int64(n))
    }
}

/**
 * @brief 创建并压入空表
 * @param L Lua 状态机指针
 * @param narr 数组部分预分配容量
 * @param nrec 哈希部分预分配容量
 */
public func lua_createtable_cj(L: CPointer<Unit>, narr: Int32, nrec: Int32): Unit {
    unsafe {
        lua_createtable(L, narr, nrec)
    }
}

/**
 * @brief 创建完整 userdata 并压栈（Lua 5.5 的 lua_newuserdatauv，1 个 uservalue）
 * @param L Lua 状态机指针
 * @param sz 字节大小
 * @return userdata 内存指针
 */
public func lua_newuserdata_cj(L: CPointer<Unit>, sz: UIntNative): CPointer<Unit> {
    unsafe {
        lua_newuserdatauv(L, sz, 1)
    }
}

/**
 * @brief 取指定索引对象的元表并压栈
 * @param L Lua 状态机指针
 * @param objindex 对象索引
 * @return 1 表示存在元表，0 表示没有
 */
public func lua_getmetatable_cj(L: CPointer<Unit>, objindex: Int32): Int32 {
    unsafe {
        lua_getmetatable(L, objindex)
    }
}

// =============================================================================
// Set 函数（stack → Lua）
// =============================================================================

/**
 * @brief 弹出栈顶值并写入全局变量（Lua 5.5 真实函数 lua_setglobal）
 * @param L Lua 状态机指针
 * @param name 全局变量名
 */
public func lua_setglobal_cj(L: CPointer<Unit>, name: CString): Unit {
    unsafe {
        lua_setglobal(L, name)
    }
}

/**
 * @brief 弹出栈顶值并写入表字段
 * @param L Lua 状态机指针
 * @param idx 表索引
 * @param k 字段名
 */
public func lua_setfield_cj(L: CPointer<Unit>, idx: Int32, k: CString): Unit {
    unsafe {
        lua_setfield(L, idx, k)
    }
}

/**
 * @brief 弹出栈顶值并原始写入整数键
 * @param L Lua 状态机指针
 * @param idx 表索引
 * @param n 整数键（lua_Integer）
 */
public func lua_rawseti_cj(L: CPointer<Unit>, idx: Int32, n: Int32): Unit {
    unsafe {
        lua_rawseti(L, idx, Int64(n))
    }
}

/**
 * @brief 弹出栈顶值并设为指定索引对象的元表
 * @param L Lua 状态机指针
 * @param objindex 对象索引
 * @return 1 表示设置成功
 */
public func lua_setmetatable_cj(L: CPointer<Unit>, objindex: Int32): Int32 {
    unsafe {
        lua_setmetatable(L, objindex)
    }
}

// =============================================================================
// 受保护调用（Lua 5.5 的 lua_pcallk / lua_callk）
// =============================================================================

private func _nullKFunc(): CFunc<(CPointer<Unit>, Int32, IntNative) -> Int32> {
    CFunc<(CPointer<Unit>, Int32, IntNative) -> Int32>(CPointer<Int8>())
}

/**
 * @brief 调用 Lua 函数（lua_call 宏展开为 lua_callk，无 continuation）
 * @param L Lua 状态机指针
 * @param nargs 参数个数
 * @param nresults 返回值个数（LUA_MULTRET 可变）
 */
public func lua_call_cj(L: CPointer<Unit>, nargs: Int32, nresults: Int32): Unit {
    unsafe {
        lua_callk(L, nargs, nresults, 0, _nullKFunc())
    }
}

/**
 * @brief 受保护调用 Lua 函数（lua_pcall 宏展开为 lua_pcallk，无 continuation）
 * @param L Lua 状态机指针
 * @param nargs 参数个数
 * @param nresults 返回值个数
 * @param errfunc 错误处理函数索引（0 表示无）
 * @return 状态码（LUA_OK 等）
 */
public func lua_pcall_cj(L: CPointer<Unit>, nargs: Int32, nresults: Int32, errfunc: Int32): Int32 {
    unsafe {
        lua_pcallk(L, nargs, nresults, errfunc, 0, _nullKFunc())
    }
}

// =============================================================================
// 杂项函数
// =============================================================================

/**
 * @brief 抛出错误（不返回）
 * @param L Lua 状态机指针
 * @return 不返回
 */
public func lua_error_cj(L: CPointer<Unit>): Int32 {
    unsafe {
        lua_error(L)
    }
}

/**
 * @brief 表遍历（用于 for 循环）
 * @param L Lua 状态机指针
 * @param idx 表的索引
 * @return 1 有更多元素，0 遍历结束
 */
public func lua_next_cj(L: CPointer<Unit>, idx: Int32): Int32 {
    unsafe {
        lua_next(L, idx)
    }
}

/**
 * @brief 控制垃圾回收器
 * @param L Lua 状态机指针
 * @param what 操作码（GcOption / LUA_GC*）
 * @param data 附加数据
 * @return 操作结果（依 what 不同而异）
 */
public func lua_gc_cj(L: CPointer<Unit>, what: Int32, data: Int32): Int32 {
    unsafe {
        lua_gc(L, what, data)
    }
}

// =============================================================================
// 辅助库函数（lauxlib.h，Lua 5.5.1 真实符号）
// =============================================================================

/**
 * @brief 创建新的 Lua 状态机（使用默认内存分配器）
 * @return 新的 lua_State 指针
 */
public func luaL_newstate_cj(): CPointer<Unit> {
    unsafe {
        luaL_newstate()
    }
}

/**
 * @brief 打开所有标准库（Lua 5.5 的 luaL_openlibs 宏展开为 luaL_openselectedlibs）
 * @param L Lua 状态机指针
 */
public func luaL_openlibs_cj(L: CPointer<Unit>): Unit {
    unsafe {
        luaL_openselectedlibs(L, -1, 0)
    }
}

/**
 * @brief 从文件加载 Lua 代码块（Lua 5.5 的 luaL_loadfile 宏展开为 luaL_loadfilex）
 * @param L Lua 状态机指针
 * @param filename 文件名
 * @return 状态码
 */
public func luaL_loadfile_cj(L: CPointer<Unit>, filename: CString): Int32 {
    unsafe {
        luaL_loadfilex(L, filename, CString(CPointer<UInt8>()))
    }
}

/**
 * @brief 从缓冲区加载 Lua 代码块（Lua 5.5 的 luaL_loadbuffer 宏展开为 luaL_loadbufferx）
 * @param L Lua 状态机指针
 * @param buff 缓冲区指针
 * @param sz 缓冲区大小
 * @param name 代码块名称
 * @return 状态码
 */
public func luaL_loadbuffer_cj(L: CPointer<Unit>, buff: CString, sz: UIntNative, name: CString): Int32 {
    unsafe {
        luaL_loadbufferx(L, buff, sz, name, CString(CPointer<UInt8>()))
    }
}

/**
 * @brief 从字符串加载 Lua 代码块
 * @param L Lua 状态机指针
 * @param s Lua 代码字符串
 * @return 状态码
 */
public func luaL_loadstring_cj(L: CPointer<Unit>, s: CString): Int32 {
    unsafe {
        luaL_loadstring(L, s)
    }
}

/**
 * @brief 创建新的命名元表并压栈
 * @param L Lua 状态机指针
 * @param tname 元表名
 * @return 1 表示新建，0 表示已存在
 */
public func luaL_newmetatable_cj(L: CPointer<Unit>, tname: CString): Int32 {
    unsafe {
        luaL_newmetatable(L, tname)
    }
}

/**
 * @brief 弹出栈顶表并设为栈顶对象的元表
 * @param L Lua 状态机指针
 * @param tname 注册表中的元表名
 */
public func luaL_setmetatable_cj(L: CPointer<Unit>, tname: CString): Unit {
    unsafe {
        luaL_setmetatable(L, tname)
    }
}

/**
 * @brief 弹出栈顶值并创建注册表引用
 * @param L Lua 状态机指针
 * @param t 表索引（通常为 LUA_REGISTRYINDEX）
 * @return 引用 id（LUA_REFNIL / LUA_NOREF 表示常量值）
 */
public func luaL_ref_cj(L: CPointer<Unit>, t: Int32): Int32 {
    unsafe {
        luaL_ref(L, t)
    }
}

/**
 * @brief 释放注册表引用
 * @param L Lua 状态机指针
 * @param t 表索引（通常为 LUA_REGISTRYINDEX）
 * @param ref 引用 id
 */
public func luaL_unref_cj(L: CPointer<Unit>, t: Int32, ref: Int32): Unit {
    unsafe {
        luaL_unref(L, t, ref)
    }
}
