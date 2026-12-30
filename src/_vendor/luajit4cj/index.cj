/**
 * @file luajit4cj 包入口
 * @brief luajit4cj 根包声明（Lua 5.5.1 兼容绑定）
 * @explain luajit4cj 是 three 引擎内置的 Lua C API 绑定层。自 LuaJIT 迁移后，
 *         native 与 WASI 两端统一直接对接 Lua 5.5.1 原生 C API（无 Lua 5.1 兼容层），
 *         包名沿用 luajit4cj 以保持既有引用路径不变。
 *         提供以下子包（通过完整包路径引用）：
 *         - luajit4cj.luajit — Lua 5.5.1 核心 API 绑定
 *           （lua.h / lauxlib.h / lualib.h 的全部公开 API）
 *         包含：
 *         - ffi.cj — foreign 函数声明（包级私有）
 *         - ffi_exports.cj — 安全包装函数（公开，_cj 后缀）
 *         - types.cj — 枚举类型（LuaType / LuaStatus / GcOption / HookEvent 等）
 *         - constants.cj — 常量（伪索引 / 类型码 / GC 码 / 标准库名等）
 */
protected package three._vendor.luajit4cj
