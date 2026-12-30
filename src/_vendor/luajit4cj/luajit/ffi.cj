/**
 * @file luajit4cj.luajit CFFI 函数声明（Lua 5.5.1 C API）
 * @brief Lua 5.5.1 核心 C API 的 foreign 函数声明（无 Lua 5.1/LuaJIT 兼容层）
 * @explain 本文件按 Lua 5.5.1（lua.h / lauxlib.h / lualib.h）的 C ABI 直接声明所用 API，
 *         native 与 WASI 两端统一链接同一版 Lua 5.5.1 静态库（three.cj-cxx-cjcj 与
 *         three.cj-cxx-hub 各自构建的 lua-5.5.1 静态库）。
 *         Lua 5.5 中已是宏或改名的接口（lua_pcall / lua_call / lua_compare / lua_rawlen /
 *         lua_newuserdatauv / luaL_load* x 等）一律调用真实 C 符号，不再经过 C 兼容层。
 *         lua_State 为不透明指针（CPointer<Unit>）；lua_CFunction 使用 CFunc；
 *         lua_Number 为 Float64；lua_Integer 为 Int64；lua_KContext 为 IntNative。
 * @note 本文件的函数是包级私有，外部调用请使用 ffi_exports.cj 中的 _cj 包装。
 */
protected package three._vendor.luajit4cj.luajit

// =============================================================================
// 状态操作（State manipulation）
// =============================================================================

@FastNative
foreign func lua_newstate(f: CFunc<(CPointer<Unit>, CPointer<Unit>, UIntNative, UIntNative) -> CPointer<Unit>>, ud: CPointer<Unit>, seed: UInt32): CPointer<Unit>

@FastNative
foreign func lua_close(L: CPointer<Unit>): Unit

// =============================================================================
// 基本栈操作（Basic stack manipulation）
// =============================================================================

@FastNative
foreign func lua_gettop(L: CPointer<Unit>): Int32

@FastNative
foreign func lua_settop(L: CPointer<Unit>, idx: Int32): Unit

@FastNative
foreign func lua_pushvalue(L: CPointer<Unit>, idx: Int32): Unit

@FastNative
foreign func lua_rotate(L: CPointer<Unit>, idx: Int32, n: Int32): Unit

@FastNative
foreign func lua_copy(L: CPointer<Unit>, fromidx: Int32, toidx: Int32): Unit

@FastNative
foreign func lua_checkstack(L: CPointer<Unit>, sz: Int32): Int32

@FastNative
foreign func lua_xmove(from: CPointer<Unit>, to: CPointer<Unit>, n: Int32): Unit

// =============================================================================
// 栈访问函数（Access functions — stack → C）
// =============================================================================

@FastNative
foreign func lua_isnumber(L: CPointer<Unit>, idx: Int32): Int32

@FastNative
foreign func lua_isstring(L: CPointer<Unit>, idx: Int32): Int32

@FastNative
foreign func lua_iscfunction(L: CPointer<Unit>, idx: Int32): Int32

@FastNative
foreign func lua_isuserdata(L: CPointer<Unit>, idx: Int32): Int32

@FastNative
foreign func lua_type(L: CPointer<Unit>, idx: Int32): Int32

@FastNative
foreign func lua_typename(L: CPointer<Unit>, tp: Int32): CString

@FastNative
foreign func lua_rawequal(L: CPointer<Unit>, idx1: Int32, idx2: Int32): Int32

@FastNative
foreign func lua_compare(L: CPointer<Unit>, idx1: Int32, idx2: Int32, op: Int32): Int32

@FastNative
foreign func lua_toboolean(L: CPointer<Unit>, idx: Int32): Int32

@FastNative
foreign func lua_tolstring(L: CPointer<Unit>, idx: Int32, len: CPointer<UIntNative>): CString

// lua_rawlen 返回 lua_Unsigned（Lua 5.5 中为 64 位无符号整数，wasm32 下也是 i64）
@FastNative
foreign func lua_rawlen(L: CPointer<Unit>, idx: Int32): Int64

@FastNative
foreign func lua_touserdata(L: CPointer<Unit>, idx: Int32): CPointer<Unit>

@FastNative
foreign func lua_tonumberx(L: CPointer<Unit>, idx: Int32, isnum: CPointer<Int32>): Float64

@FastNative
foreign func lua_tointegerx(L: CPointer<Unit>, idx: Int32, isnum: CPointer<Int32>): Int64

// =============================================================================
// 压栈函数（Push functions — C → stack）
// =============================================================================

@FastNative
foreign func lua_pushnil(L: CPointer<Unit>): Unit

@FastNative
foreign func lua_pushnumber(L: CPointer<Unit>, n: Float64): Unit

@FastNative
foreign func lua_pushinteger(L: CPointer<Unit>, n: Int64): Unit

@FastNative
foreign func lua_pushlstring(L: CPointer<Unit>, s: CString, l: UIntNative): CString

@FastNative
foreign func lua_pushstring(L: CPointer<Unit>, s: CString): CString

@FastNative
foreign func lua_pushcclosure(L: CPointer<Unit>, fn: CFunc<(CPointer<Unit>) -> Int32>, n: Int32): Unit

@FastNative
foreign func lua_pushboolean(L: CPointer<Unit>, b: Int32): Unit

// =============================================================================
// Get 函数（Lua → stack）
// =============================================================================

@FastNative
foreign func lua_getglobal(L: CPointer<Unit>, name: CString): Int32

@FastNative
foreign func lua_gettable(L: CPointer<Unit>, idx: Int32): Int32

@FastNative
foreign func lua_getfield(L: CPointer<Unit>, idx: Int32, k: CString): Int32

@FastNative
foreign func lua_rawget(L: CPointer<Unit>, idx: Int32): Int32

@FastNative
foreign func lua_rawgeti(L: CPointer<Unit>, idx: Int32, n: Int64): Int32

@FastNative
foreign func lua_createtable(L: CPointer<Unit>, narr: Int32, nrec: Int32): Unit

@FastNative
foreign func lua_newuserdatauv(L: CPointer<Unit>, sz: UIntNative, nuvalue: Int32): CPointer<Unit>

@FastNative
foreign func lua_getmetatable(L: CPointer<Unit>, objindex: Int32): Int32

// =============================================================================
// Set 函数（stack → Lua）
// =============================================================================

@FastNative
foreign func lua_setglobal(L: CPointer<Unit>, name: CString): Unit

@FastNative
foreign func lua_settable(L: CPointer<Unit>, idx: Int32): Unit

@FastNative
foreign func lua_setfield(L: CPointer<Unit>, idx: Int32, k: CString): Unit

@FastNative
foreign func lua_rawset(L: CPointer<Unit>, idx: Int32): Unit

@FastNative
foreign func lua_rawseti(L: CPointer<Unit>, idx: Int32, n: Int64): Unit

@FastNative
foreign func lua_setmetatable(L: CPointer<Unit>, objindex: Int32): Int32

// =============================================================================
// 加载与调用（Load and call functions，Lua 5.5.1 真实符号）
// =============================================================================

foreign func lua_callk(L: CPointer<Unit>, nargs: Int32, nresults: Int32, ctx: IntNative, k: CFunc<(CPointer<Unit>, Int32, IntNative) -> Int32>): Unit

foreign func lua_pcallk(L: CPointer<Unit>, nargs: Int32, nresults: Int32, errfunc: Int32, ctx: IntNative, k: CFunc<(CPointer<Unit>, Int32, IntNative) -> Int32>): Int32

foreign func lua_load(L: CPointer<Unit>, reader: CFunc<(CPointer<Unit>, CPointer<Unit>, CPointer<UIntNative>) -> CString>, dt: CPointer<Unit>, chunkname: CString, mode: CString): Int32

@FastNative
foreign func lua_dump(L: CPointer<Unit>, writer: CFunc<(CPointer<Unit>, CPointer<Unit>, UIntNative, CPointer<Unit>) -> Int32>, data: CPointer<Unit>, strip: Int32): Int32

// =============================================================================
// 协程函数（Coroutine functions）
// =============================================================================

@FastNative
foreign func lua_yieldk(L: CPointer<Unit>, nresults: Int32, ctx: IntNative, k: CFunc<(CPointer<Unit>, Int32, IntNative) -> Int32>): Int32

@FastNative
foreign func lua_resume(L: CPointer<Unit>, from: CPointer<Unit>, narg: Int32, nres: CPointer<Int32>): Int32

@FastNative
foreign func lua_status(L: CPointer<Unit>): Int32

@FastNative
foreign func lua_isyieldable(L: CPointer<Unit>): Int32

// =============================================================================
// GC 与杂项函数
// =============================================================================

foreign func lua_gc(L: CPointer<Unit>, what: Int32, data: Int32): Int32

foreign func lua_error(L: CPointer<Unit>): Int32

@FastNative
foreign func lua_next(L: CPointer<Unit>, idx: Int32): Int32

@FastNative
foreign func lua_concat(L: CPointer<Unit>, n: Int32): Unit

// Lua 5.5.1 的 lua_version 直接返回 lua_Number
@FastNative
foreign func lua_version(L: CPointer<Unit>): Float64

// =============================================================================
// 辅助库（lauxlib.h，Lua 5.5.1 真实符号）
// =============================================================================

@FastNative
foreign func luaL_newmetatable(L: CPointer<Unit>, tname: CString): Int32

@FastNative
foreign func luaL_setmetatable(L: CPointer<Unit>, tname: CString): Unit

@FastNative
foreign func luaL_ref(L: CPointer<Unit>, t: Int32): Int32

@FastNative
foreign func luaL_unref(L: CPointer<Unit>, t: Int32, ref: Int32): Unit

foreign func luaL_loadfilex(L: CPointer<Unit>, filename: CString, mode: CString): Int32

foreign func luaL_loadbufferx(L: CPointer<Unit>, buff: CString, sz: UIntNative, name: CString, mode: CString): Int32

foreign func luaL_loadstring(L: CPointer<Unit>, s: CString): Int32

@FastNative
foreign func luaL_newstate(): CPointer<Unit>

@FastNative
foreign func luaL_openselectedlibs(L: CPointer<Unit>, load: Int32, preload: Int32): Unit
