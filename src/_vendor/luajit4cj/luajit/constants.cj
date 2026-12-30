/**
 * @file luajit4cj.luajit 常量定义
 * @brief Lua 5.5.1 核心 API 的常量
 * @explain 本文件包含 lua.h / lauxlib.h / lualib.h 中全部 #define 常量的
 *         仓颉版本（过滤编译宏），直接映射自 Lua 5.5.1 C 头文件。
 * @note 枚举值（类型码/状态码/GC 操作码/Hook 事件等）见 types.cj。
 */
protected package three._vendor.luajit4cj.luajit

// =============================================================================
// 版本信息
// =============================================================================

/** @brief Lua 版本号（LUA_VERSION_NUM = 505） */
public const LUA_VERSION_NUM: Int32 = 505

/** @brief Lua 版本字符串（LUA_VERSION = "Lua 5.5"） */
public const LUA_VERSION: String = "Lua 5.5"

/** @brief Lua 发布版本（LUA_RELEASE = "Lua 5.5.1"） */
public const LUA_RELEASE: String = "Lua 5.5.1"

/** @brief Lua 版权声明（LUA_COPYRIGHT） */
public const LUA_COPYRIGHT: String = "Lua 5.5.1  Copyright (C) 1994-2026 Lua.org, PUC-Rio"

// =============================================================================
// 伪索引
// =============================================================================

/**
 * @brief 注册表索引（LUA_REGISTRYINDEX = -(INT_MAX/2 + 1000) = -1073742823）
 * @explain Lua 5.5 的伪索引从 INT_MAX/2 起递减，与 Lua 5.1/LuaJIT 的 -10000 不同。
 */
public const LUA_REGISTRYINDEX: Int32 = -(2147483647 / 2 + 1000)

/** @brief 主线程引用（LUA_RIDX_MAINTHREAD = 3，注册表整数索引） */
public const LUA_RIDX_MAINTHREAD: Int32 = 3

/** @brief 全局表引用（LUA_RIDX_GLOBALS = 2，注册表整数索引） */
public const LUA_RIDX_GLOBALS: Int32 = 2

// =============================================================================
// 多返回值
// =============================================================================

/** @brief 多返回值标记（LUA_MULTRET = -1） */
public const LUA_MULTRET: Int32 = -1

// =============================================================================
// 线程状态
// =============================================================================

/** @brief 成功（LUA_OK = 0） */
public const LUA_OK: Int32 = 0
/** @brief 让出（LUA_YIELD = 1） */
public const LUA_YIELD: Int32 = 1
/** @brief 运行错误（LUA_ERRRUN = 2） */
public const LUA_ERRRUN: Int32 = 2
/** @brief 语法错误（LUA_ERRSYNTAX = 3） */
public const LUA_ERRSYNTAX: Int32 = 3
/** @brief 内存错误（LUA_ERRMEM = 4） */
public const LUA_ERRMEM: Int32 = 4
/** @brief 错误处理中的错误（LUA_ERRERR = 5） */
public const LUA_ERRERR: Int32 = 5

// =============================================================================
// lauxlib 错误码
// =============================================================================

/** @brief 文件错误（LUA_ERRFILE = LUA_ERRERR + 1 = 6） */
public const LUA_ERRFILE: Int32 = 6

// =============================================================================
// 类型码（与 types.cj LuaType 对应）
// =============================================================================

/** @brief 无值（LUA_TNONE = -1） */
public const LUA_TNONE: Int32 = -1
/** @brief nil（LUA_TNIL = 0） */
public const LUA_TNIL: Int32 = 0
/** @brief 布尔（LUA_TBOOLEAN = 1） */
public const LUA_TBOOLEAN: Int32 = 1
/** @brief 轻量 userdata（LUA_TLIGHTUSERDATA = 2） */
public const LUA_TLIGHTUSERDATA: Int32 = 2
/** @brief 数值（LUA_TNUMBER = 3） */
public const LUA_TNUMBER: Int32 = 3
/** @brief 字符串（LUA_TSTRING = 4） */
public const LUA_TSTRING: Int32 = 4
/** @brief 表（LUA_TTABLE = 5） */
public const LUA_TTABLE: Int32 = 5
/** @brief 函数（LUA_TFUNCTION = 6） */
public const LUA_TFUNCTION: Int32 = 6
/** @brief 完整 userdata（LUA_TUSERDATA = 7） */
public const LUA_TUSERDATA: Int32 = 7
/** @brief 协程/线程（LUA_TTHREAD = 8） */
public const LUA_TTHREAD: Int32 = 8

// =============================================================================
// 比较操作（lua_compare 的 op 参数）
// =============================================================================

/** @brief 相等比较（LUA_OPEQ = 0） */
public const LUA_OPEQ: Int32 = 0
/** @brief 小于比较（LUA_OPLT = 1） */
public const LUA_OPLT: Int32 = 1
/** @brief 小于等于比较（LUA_OPLE = 2） */
public const LUA_OPLE: Int32 = 2

// =============================================================================
// 栈
// =============================================================================

/** @brief C 函数最小可用栈空间（LUA_MINSTACK = 20） */
public const LUA_MINSTACK: Int32 = 20

// =============================================================================
// 其他 lua.h / luaconf.h 常量
// =============================================================================

/** @brief 调试信息短源码缓冲大小（LUA_IDSIZE = 60，luaconf.h） */
public const LUA_IDSIZE: Int32 = 60

/** @brief 模式匹配最大捕获数（LUA_MAXCAPTURES = 32，lstrlib.c 默认值） */
public const LUA_MAXCAPTURES: Int32 = 32

/** @brief 目录分隔符（LUA_DIRSEP，Windows 为 "\\"） */
public const LUA_DIRSEP: String = "\\"

/** @brief 路径列表分隔符（LUA_PATHSEP，Windows 为 ";"） */
public const LUA_PATHSEP: String = ";"

/** @brief 路径模板占位符（LUA_PATH_MARK = "?"） */
public const LUA_PATH_MARK: String = "?"

// =============================================================================
// GC 操作码（与 types.cj GcOption 对应）
// =============================================================================

/** @brief 停止 GC（LUA_GCSTOP = 0） */
public const LUA_GCSTOP: Int32 = 0
/** @brief 重启 GC（LUA_GCRESTART = 1） */
public const LUA_GCRESTART: Int32 = 1
/** @brief 执行完整 GC 周期（LUA_GCCOLLECT = 2） */
public const LUA_GCCOLLECT: Int32 = 2
/** @brief 返回当前内存使用量 KB（LUA_GCCOUNT = 3） */
public const LUA_GCCOUNT: Int32 = 3
/** @brief 返回当前内存使用量余数字节（LUA_GCCOUNTB = 4） */
public const LUA_GCCOUNTB: Int32 = 4
/** @brief 执行 GC 步骤（LUA_GCSTEP = 5） */
public const LUA_GCSTEP: Int32 = 5
/** @brief 返回 GC 是否运行（LUA_GCISRUNNING = 6） */
public const LUA_GCISRUNNING: Int32 = 6
/** @brief 切换分代模式（LUA_GCGEN = 7） */
public const LUA_GCGEN: Int32 = 7
/** @brief 切换增量模式（LUA_GCINC = 8） */
public const LUA_GCINC: Int32 = 8
/** @brief 设置/读取 GC 参数（LUA_GCPARAM = 9） */
public const LUA_GCPARAM: Int32 = 9

// =============================================================================
// Debug Hook 事件码
// =============================================================================

/** @brief 函数调用（LUA_HOOKCALL = 0） */
public const LUA_HOOKCALL: Int32 = 0
/** @brief 函数返回（LUA_HOOKRET = 1） */
public const LUA_HOOKRET: Int32 = 1
/** @brief 行执行（LUA_HOOKLINE = 2） */
public const LUA_HOOKLINE: Int32 = 2
/** @brief 计数触发（LUA_HOOKCOUNT = 3） */
public const LUA_HOOKCOUNT: Int32 = 3
/** @brief 尾调用（LUA_HOOKTAILCALL = 4） */
public const LUA_HOOKTAILCALL: Int32 = 4

// =============================================================================
// Debug Hook 掩码
// =============================================================================

/** @brief 调用掩码（LUA_MASKCALL = 1 << 0） */
public const LUA_MASKCALL: Int32 = 1 << 0
/** @brief 返回掩码（LUA_MASKRET = 1 << 1） */
public const LUA_MASKRET: Int32 = 1 << 1
/** @brief 行掩码（LUA_MASKLINE = 1 << 2） */
public const LUA_MASKLINE: Int32 = 1 << 2
/** @brief 计数掩码（LUA_MASKCOUNT = 1 << 3） */
public const LUA_MASKCOUNT: Int32 = 1 << 3

// =============================================================================
// lauxlib 引用常量
// =============================================================================

/** @brief 无引用（LUA_NOREF = -2） */
public const LUA_NOREF: Int32 = -2
/** @brief 引用 nil（LUA_REFNIL = -1） */
public const LUA_REFNIL: Int32 = -1

// =============================================================================
// 标准库名
// =============================================================================

/** @brief 全局表库名（LUA_GNAME = "_G"） */
public const LUA_GNAME: String = "_G"
/** @brief 协程库名（LUA_COLIBNAME） */
public const LUA_COLIBNAME: String = "coroutine"
/** @brief 数学库名（LUA_MATHLIBNAME） */
public const LUA_MATHLIBNAME: String = "math"
/** @brief 字符串库名（LUA_STRLIBNAME） */
public const LUA_STRLIBNAME: String = "string"
/** @brief UTF-8 库名（LUA_UTF8LIBNAME） */
public const LUA_UTF8LIBNAME: String = "utf8"
/** @brief 表库名（LUA_TABLIBNAME） */
public const LUA_TABLIBNAME: String = "table"
/** @brief I/O 库名（LUA_IOLIBNAME） */
public const LUA_IOLIBNAME: String = "io"
/** @brief OS 库名（LUA_OSLIBNAME） */
public const LUA_OSLIBNAME: String = "os"
/** @brief 包库名（LUA_LOADLIBNAME） */
public const LUA_LOADLIBNAME: String = "package"
/** @brief 调试库名（LUA_DBLIBNAME） */
public const LUA_DBLIBNAME: String = "debug"
