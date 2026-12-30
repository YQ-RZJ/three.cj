<div align="center">
<img alt="" src="./doc/asstes/three.cj-logo.svg" style="display: inline-block;width:128px;height:128px"/>
<h1>three.cj</h1>
</div>

<p align="center">
<img alt="" src="https://img.shields.io/badge/version-1.5.0-red" style="display: inline-block;" />
<img alt="" src="https://img.shields.io/badge/cjcj-v0.0.7↑-yellow" style="display: inline-block;" />
<img alt="" src="https://img.shields.io/badge/domain-Computer_Graphics-8A2BE2" style="display: inline-block;" />
<img alt="" src="https://img.shields.io/badge/platform-跨平台-lightgrey" style="display: inline-block;" />
<img alt="" src="https://img.shields.io/badge/Apache_2.0_License-gold" style="display: inline-block;" />
</p>

## 介绍

**three.cj** 是一个使用[仓颉编程语言](https://cangjie-lang.cn/)实现的 3D 引擎运行时，提供场景图（Scene Graph）、实体（Mesh/Points/Line/Sprite 等）、材质（Material）、灯光（Light）、相机（Camera）、几何体（Geometry）、着色器（Shader）、后期处理（Post-processing）等一整套三维渲染能力，同时集成了音频（OpenAL）、物理（Jolt）、脚本（LuaJIT）、网络（OpenSSL）、窗口与输入（SDL3）、用户交互界面（IMGUI）、性能剖析（Tracy，配套编译期零侵入宏）等子系统，覆盖 3D 应用与游戏开发的常见需求。

**'注意** three.cj 是仓颉语言首个功能完备的游戏引擎运行时，其具备极强的扩展和定制化改造能力，但直接基于其实现复杂游戏的开发工作量较大，作者建议基于引擎运行时进行高级封装、编辑器化后，或是借助AI工程的能力，再进行复杂游戏项目的开发。

### 教程与案例

本项目长期维护，关注 [Bilibili UID:3546853029185667](https://space.bilibili.com/3546853029185667) 观看视频教程与最新动态！

**'注意** 测试及案例代码可见：[链接](./doc/references/zh-cn/测试案例项目.md)

## 项目特点

### 🎯 核心特性

- **跨平台渲染后端** — 支持 Windows / HarmonyOS Next / MacOS / Linux / Android / iOS 等平台的硬件加速渲染
- **完整的场景体系** — 场景图、Object3D、相机、灯光、材质、几何体、渲染目标、辅助对象等一应俱全
- **纯仓颉数学库** — 向量（Vector2/3/4）、矩阵（Matrix2/3/4）、四元数（Quaternion）、欧拉角、颜色、包围盒/球/平面/射线等
- **丰富几何体与曲线** — Box/Capsule/Cone/Cylinder/Sphere/Torus/Extrude/Polyhedron 等参数化几何体，以及贝塞尔/样条等曲线与路径
- **多材质体系** — MeshBasic/Lambert/Phong/Standard/Physical/Toon/Matcap/Normal/Depth 等材质，支持自定义 ShaderMaterial
- **后处理管线** — 核心内置 EffectComposer/RenderPass/ShaderPass/OutputPass 等框架件；并经过 `test/windows` 下 FXAA/SMAA/SSAO/SSR/GTAO/Bloom/UnrealBloom/Outline/Glitch/Halftone 等 30+ 后期处理 Pass 项目的实际测试
- **资源加载体系** — glTF/OBJ/MTL/PLY/STL 模型，DDS/KTX/PVR/EXR/HDR/TGA 纹理，Font/Animation/Audio 等加载器，含缓存与序列化
- **资源管线** — AssetBundle 打包/按名读取 + AssetManager 异步分帧加载 + AssetCache 引用计数卸载
- **动画系统** — AnimationClip / AnimationMixer / AnimationAction / KeyframeTrack（布尔/颜色/数值/四元数/字符串/向量）
- **物理引擎集成** — 基于 Jolt 的可插拔物理后端，物理世界独立线程运行，支持刚体/角色/约束/Object3D 绑定，以及高度场地形、布料软体、载具、布娃娃等扩展物理对象与调试渲染器
- **音频子系统** — 基于 OpenAL，音频上下文 / 监听器 / 静态·位置·流式音源 / 录音 / EFX 效果与滤波器
- **脚本系统** — 基于 Lua 5.5.1，仓颉与 Lua 双向绑定 + 脚本热更新
- **游戏网络栈** — PacketWriter/PacketReader 协议编解码 + Connection/ReliableChannel 可靠传输 + Lockstep 帧同步/SnapshotBuffer 快照插值
- **窗口与输入引擎** — 基于 SDL3 的跨平台窗口引擎 v2（生命周期回调 + 每窗口独立事件泵），键盘/鼠标/触摸/手柄输入提供者
- **GUI 子系统** — 基于 ImGui（imgui4cj）的即时模式 UI（`three.window.ui`）：`WindowEngine.useGui()` 一键启用，SDL3 事件桥接 + bgfx 渲染后端自动接入（均路由到对应系统线程），提供 30+ 控件（窗口/按钮/输入框/滑条/树/列表框/颜色选择等）与布局/菜单/标签页/表格/弹窗/拖放/字体/样式主题/自定义绘制列表能力
- **性能剖析子系统** — 基于 Tracy（tracy4cj）的实时剖析（`three.profiler`）：Zone 耗时区间、帧标记、曲线图（Plot）、消息、内存事件、GPU 时间域、锁竞争、纤维（Fiber）、调用栈采样；作用域类（ProfZone/ProfGpuZone/ProfLockZone/FiberScope）实现 `Resource` 接口，可直接用于 try-with-resources；门面类带 `Prof` 前缀（ProfZone/ProfFrame/ProfPlot/ProfMessage/ProfFiber/ProfMemory 等），与同名宏不冲突，`import three.profiler.*` 与 `import three.profiler.macros.*` 可共存
- **宏 release 产物零侵入** — 日志（`three.utils.log` 宏包）与性能剖析（`three.profiler.macros` 宏包）均在**编译期（宏展开时）读取环境变量**固化档位/链路：release 构建设置 `THREE_LOG_LEVEL=off`、`THREE_PROFILER=off`（默认即 off）后，所有调用点（含参数求值、字符串插值）不生成任何指令，产物与手写无剖析代码完全一致；命中链路时展开为 try{}finally{} 包裹（异常/return 路径均正确收尾）
- **多 DPI / 高像素密度支持** — 基于 SDL3 的 `SDL_WINDOW_HIGH_PIXEL_DENSITY`，`WindowEngine` 提供 `getPixelRatio` / `getDrawableSize`，`Renderer` 区分逻辑/物理尺寸，后处理 RT 自动按 DPR 缩放
- **ECS 框架** — 内置 Entity-Component-System，支持宏辅助组件/实体/系统定义与运行时注册
- **帧调度器** — 强制队列 + 优先级队列，按时间预算裁剪，避免单帧超时
- **跨平台** — 支持 OpenHarmony、Windows、Linux、macOS 与 Android/iOS 等平台

### 📦 子包结构

| 子包 | 说明 | 目录 |
|------|------|------|
| `three.animation` | 动画系统（剪辑、混合、动作调度、关键帧轨道） | `src/animation/` |
| `three.audio` | 音频子系统（OpenAL：上下文/监听器/音源/录音/EFX） | `src/audio/` |
| `three.core` | 核心基础设施（数学、数据结构、事件、帧调度、线程、时间） | `src/core/` |
| `three.network` | 网络模块（HTTP / Socket / 协议编解码 / 可靠传输 / 帧同步与快照插值） | `src/network/` |
| `three.network.protocol` | 游戏协议编解码（PacketWriter/PacketReader 大端字节流） | `src/network/protocol/` |
| `three.network.transport` | 可靠传输（TCP Connection 组帧/心跳/重连 + UDP ReliableChannel） | `src/network/transport/` |
| `three.network.sync` | 同步模型（LockstepSession 确定性帧同步 + SnapshotBuffer 快照插值） | `src/network/sync/` |
| `three.physics` | 物理系统（Jolt：世界/刚体/角色/约束/绑定/高度场/软体/载具/布娃娃/调试渲染） | `src/physics/` |
| `three.profiler` | 性能剖析子系统（Tracy：Zone/帧标记/曲线图/消息/内存/GPU 时间域/锁竞争/纤维/采样，及自动化侵入宏） | `src/profiler/` |
| `three.renderers` | 渲染系统（bgfx 后端、相机、几何体、材质、灯光、后处理、着色器） | `src/renderers/` |
| `three.resource` | 资源加载与缓存（模型/纹理/动画加载器、序列化、资源管线） | `src/resource/` |
| `three.resource.pipeline` | 资源管线（AssetBundle 打包/读取、AssetManager 异步分帧加载、AssetCache 引用计数卸载） | `src/resource/pipeline/` |
| `three.scene` | 场景管理（场景图、实体、ECS、Object3D、射线） | `src/scene/` |
| `three.script` | 脚本系统（Lua 5.5.1 VM、双向绑定、热更新） | `src/script/` |
| `three.script.prebind` | Lua 预绑定（LuaBindingFactory/PrebindUtil，自动生成的双向绑定胶水代码） | `src/script/prebind/` |
| `three.utils` | 工具库（日志、编解码、对象池、内存、分配器） | `src/utils/` |
| `three.window` | 窗口与输入引擎（SDL3 窗口、输入提供者） | `src/window/` |
| `three.window.ui` | GUI 子系统（ImGui 控件/窗口/布局/菜单/标签页/表格/弹窗/拖放/字体/样式/绘制列表/视口/存储） | `src/window/ui/` |

## 项目结构

> 说明：目录树仅展示到目录层级，具体文件较多不再展开；`_` 前缀子目录（如 `_interfaces`、`_bgfx`、`_gfx`）为内部子包，其中 interfaces 子包仅保留接口定义。

```
three/
├── doc/                    # 项目文档
│   ├── api/                # API 文档
│   ├── asstes/             # 文档资源
│   └── references/         # 项目材料（测试案例项目说明等）
├── libs/                   # 原生库目录（各平台测试链接所需静态库，含 exclude.rsp 与 symbols_elf.map）
├── resources/              # 引擎示例资源（lua 脚本等）
├── scripts/                # 辅助脚本（详见 scripts/README_zh.md）
├── src/                    # 仓颉引擎源码（本 README 主体）
│   ├── animation/          # 动画系统
│   │   ├── _interfaces/    # 接口子包（IAnimationClip/IKeyframeTrack）
│   │   ├── blend/          # 动画混合与动作调度（AnimationMixer/Action/KeyframeTrack/PropertyBinding）
│   │   ├── clip/           # 动画剪辑（AnimationClip/AnimationUtils）
│   │   ├── offline/        # 离线动画（叠加动画构建器/烘焙）
│   │   ├── skeletal/       # 骨骼动画（骨骼/动画事件系统）
│   │   └── tracks/         # 关键帧轨道（Boolean/Color/Number/Quaternion/String/Vector）
│   ├── audio/              # 音频子系统（OpenAL）
│   │   ├── _interfaces/    # 接口子包（IAudioEffect/IAudioEffectSlot/IAudioFilter）
│   │   ├── capture/        # 录音（AudioRecorder）
│   │   ├── device/         # 音频上下文（AudioContext）
│   │   ├── listener/       # 音频监听器（AudioListener）
│   │   ├── mixer/          # EFX 效果与滤波器（AudioEffect/AudioFilter/AudioEffectSlot）
│   │   └── source/         # 音频源（Audio/PositionalAudio/StreamingAudio/AudioBuffer）
│   ├── core/               # 核心基础设施
│   │   ├── _interfaces/    # 接口子包（IBackground/IMaterial/IAttributeReader/IQueue...）
│   │   ├── dispatch/       # 帧调度（FrameDispatch/FrameTask）
│   │   ├── dsa/            # 数据结构（BinaryHeap/BinaryPatriciaTrie/BitArray/Queue/RingBuffer/Stack...）
│   │   ├── event/          # 事件系统（EventDispatcher/EventFactory/EventManager）
│   │   ├── math/           # 数学库（向量/矩阵/四元数/颜色/插值/包围盒/射线...）
│   │   │   ├── interpolants/ # 插值器（线性/贝塞尔/离散/三次/四元数）
│   │   │   └── soa/        # SoA 数据布局数学（4-wide 标量浮点模拟 SIMD 通道）
│   │   ├── system/         # 系统信息（System/SystemInfo）
│   │   ├── thread/         # 线程与同步（Thread/SThread/Sync/RecursiveMutex）
│   │   └── time/           # 时间（Clock/Timer）
│   ├── network/            # 网络模块
│   │   ├── _interfaces/    # 接口子包（ISocketListener）
│   │   ├── http/           # HTTP 客户端（基于 httpclient4cj）
│   │   ├── protocol/       # 游戏协议编解码（PacketCodec：PacketWriter/PacketReader 大端字节流）
│   │   ├── socket/         # Socket 客户端/服务器/UDP
│   │   ├── sync/           # 同步模型（Lockstep：LockstepSession 帧同步/SnapshotBuffer 快照插值）
│   │   └── transport/      # 可靠传输（Connection：TCP 组帧/心跳/重连；ReliableChannel：可靠 UDP）
│   ├── physics/            # 物理系统（Jolt）
│   │   ├── _interfaces/    # 接口子包（IPhysicsBackend）
│   │   ├── backend/        # 物理后端适配（JoltBackend）
│   │   ├── binding/        # Object3D ↔ 刚体绑定（PhysicsBinding）
│   │   ├── body/           # 刚体（RigidBody）
│   │   ├── character/      # 角色控制器（Character）
│   │   ├── common/         # 后端无关物理数据类型（PhysicsCommon：枚举/结构/类，公开 API）
│   │   ├── constraint/     # 约束/关节（Constraint）
│   │   ├── debug/          # 物理调试渲染（DebugRenderer：线段/三角形缓存桥接）
│   │   ├── heightfield/    # 高度场地形（HeightField）
│   │   ├── ragdoll/        # 布娃娃（Ragdoll）
│   │   ├── softbody/       # 软体/布料（SoftBody）
│   │   ├── vehicle/        # 载具（Vehicle：车轮/悬挂/引擎/差速器）
│   │   └── world/          # 物理世界门面（PhysicsWorld，独立物理线程）
│   ├── profiler/           # 性能剖析子系统（Tracy）
│   │   └── macros/         # 自动化侵入宏（@Zone/@Plot/@Message/...，由 THREE_PROFILER 门控）
│   ├── renderers/          # 渲染系统（Gfx 抽象 + bgfx 后端）
│   │   ├── _bgfx/          # bgfx 后端实现（BgfxBackend/材质/灯光/阴影/渲染状态/着色器缓存）
│   │   ├── _gfx/           # Gfx 渲染抽象层（GfxDefs/GfxTypes：后端无关枚举/状态位/描述结构）
│   │   ├── _interfaces/    # 接口子包（ICamera/IRenderer/IRenderBackend/IRenderTarget...）
│   │   ├── xr/             # XR 扩展（XR 控制器/深度感知/管理器，对照 WebXR）
│   │   ├── buffer/         # 顶点/索引缓冲（BufferAttribute/InstancedBuffer...）
│   │   ├── cameras/        # 相机（Perspective/Orthographic/Stereo/Cube/Array/CameraView）
│   │   ├── common/         # 渲染公共层（Renderer/RenderList/Pipeline/Backend/BindGroup...）
│   │   ├── geometry/       # 几何体与曲线（Box/Capsule/Cone/Cylinder/Sphere/Torus/Extrude/Path...）
│   │   ├── helpers/        # 辅助对象（AxesHelper/GridHelper/ArrowHelper/BoxHelper...）
│   │   ├── lights/         # 灯光（Ambient/Directional/Point/Spot/Hemisphere/RectArea/LightProbe）
│   │   ├── materials/      # 材质（Basic/Lambert/Phong/Standard/Physical/Toon/Matcap...）
│   │   ├── postprocessing/ # 后期处理（FXAA/SMAA/SSAO/SSR/GTAO/Bloom/UnrealBloom/Outline...）
│   │   ├── rendertarget/   # 渲染目标（RenderTarget/RenderTarget3D）
│   │   ├── shaders/        # 着色器（ShaderChunk/ShaderLib/ShaderCompiler/ShaderVariant）
│   │   │   ├── ShaderChunk/ # 着色器代码块
│   │   │   └── ShaderLib/   # 着色器库
│   │   └── textures/       # 纹理（CanvasTexture/CubeTexture/CompressedTexture...）
│   ├── resource/           # 资源加载与缓存
│   │   ├── archive/        # 压缩包归档（ZIP 解析/逐条目解压/CRC32 校验/落盘展开）
│   │   ├── cache/          # 资源缓存（Cache）
│   │   ├── loader/         # 加载器（glTF/OBJ/MTL/PLY/STL/DDS/KTX/PVR/EXR/HDR/TGA/Font...）
│   │   ├── pipeline/       # 资源管线（AssetBundle/AssetBundleBuilder 打包读取、AssetManager 异步分帧加载、AssetCache 引用计数卸载）
│   │   └── serializer/     # 序列化（Serializer）
│   │       └── macros/     # 序列化宏包（重公开 cjfast_json 注解宏）
│   ├── scene/              # 场景管理
│   │   ├── _interfaces/    # 接口子包（IScene/IMesh/IGroup）
│   │   ├── ecs/            # ECS 框架（World/Entity/Component/System/Registry）
│   │   │   └── macros/     # ECS 宏（Component/Entity/System 宏）
│   │   ├── entity/         # 可渲染实体（Mesh/Points/Line/Sprite/SkinnedMesh/InstancedMesh/LOD/BatchedMesh）
│   │   ├── objects/        # 3D 对象基类（Object3D/Raycaster/Layers）
│   │   └── scenegraph/     # 场景图（Scene/Group/Fog/FogExp2/ClippingGroup）
│   ├── script/             # 脚本系统（Lua 5.5.1）
│   │   ├── binding/        # 仓颉 ↔ Lua 双向绑定（LuaBinder）
│   │   ├── hotreload/      # 脚本热更新（LuaHotReload）
│   │   ├── prebind/        # Lua 预绑定（LuaBindingFactory/PrebindUtil，含 _renderers_*/_animation_* 等自动生成绑定文件）
│   │   └── vm/             # Lua 5.5.1 VM 封装（LuaVM/LuaValue/LuaTable/LuaFunction/LuaError）
│   ├── utils/              # 工具库
│   │   ├── _interfaces/    # 接口子包（IPoolObject/IReleasable）
│   │   ├── allocator/      # 对象 ID 分配器（IdAllocator）
│   │   ├── constants/      # 常量
│   │   ├── encode/         # 编解码（Base64/MD5/SHA/Hash/Hex/UUID/UrlEncode）
│   │   ├── log/            # 日志（Logger，五级分级）
│   │   │   └── macros/     # 日志宏包（LogMacros，宏展开时读取环境变量固化分级）
│   │   ├── memory/         # 内存工具（指针数组/内存转换）
│   │   ├── pool/           # 对象池（ObjectPool/PoolManager）
│   │   └── safe/           # 安全托管（IReleasable 可释放接口、Safe<T> GC 兜底自动释放包装）
│   └── window/             # 窗口与输入引擎（WindowEngine v2 + 输入提供者）
│       └── ui/             # 即时模式 UI（ImGui 控件/布局/菜单/标签页/表格/弹窗/拖放/字体/样式/绘制）
├── tools/                  # 跨平台辅助工具（platform 分目录）
└── test/                   # 测试项目
    ├── bin-reuse/          # 二进制产物复用示例（bin-dependencies + three-deps.a，下载 release 产物直接使用引擎）
    ├── general/            # 通用功能测试（数学/数据结构/ECS/网络/资源管线/序列化/编码...）
    ├── ohos/               # HarmonyOS 测试工程（audio/base/gui/pc/physics）
    └── windows/            # Windows 测试案例（boxshow/geometries/materials/helpers/后期处理/glTF/physics/gui/animation/audio/xr/ssr/gtao/IBL/compute/storage_texture...）
```

## 环境要求

| 依赖 | 版本 | 说明 |
|------|------|------|
| 仓颉编译器 | >= 1.1.0 | 仓颉编程语言编译器（cjc） |
| cjpm | >= 1.1.0 | 仓颉包管理器 |
| bgfx4cj | — | bgfx 渲染库仓颉封装 |
| openalsoft4cj | — | OpenAL 音频库封装 |
| jolt4cj | — | Jolt 物理引擎封装 |
| luajit4cj | — | Lua 5.5.1 脚本引擎绑定（沿用包名） |
| httpclient4cj | — | HTTP 客户端封装 |
| fastjson | — | JSON 序列化 |
| sdl4cj | — | SDL3 窗口/输入封装 |
| imgui4cj | — | ImGui 即时模式 UI 封装 |
| tracy4cj | — | Tracy 实时性能剖析封装 |
| cjcj-wasm | 0.0.8 | WebAssembly（wasm32-wasi）构建工具链，仅 wasm 构建需要 |
| DevEco NDK / OHOS SDK | — | HarmonyOS 平台构建需要 |

> 依赖库通过 `cjpm.toml` 的 git 依赖自动拉取；项目依赖的静态库文件按需置入 `libs/` 目录。
>
> three.cj 的底层依赖库源码开源仓库位于：[three.cj-cxx(github)](https://github.com/YQ-RZJ/three.cj-cxx)（[three.cj-cxx(gitcode)](https://atomgit.com/yq24w/three.cj-cxx)）

## 构建与使用

### 方式一（推荐）：使用预构建二进制产物

推荐直接复用引擎 CI 发布的静态产物，无需自行编译引擎、收集依赖库或处理符号冲突：

1. 参考 [`test/bin-reuse`](./test/bin-reuse/README_zh.md) 项目，下载与本机平台匹配的
   静态产物包 `three-<os>-<arch>-static.zip`，解压置入工程的 `libs/` 目录；
2. 参考 [`test/bin-reuse/cjpm.toml`](./test/bin-reuse/cjpm.toml)，为目标平台添加
   `[target.<triple>.bin-dependencies]` 的 `path-option`（各模块目录），
   并在 `link-option` 中声明 `-L libs -l:three-deps.a` + 该平台系统库清单；
3. 编译运行：

```bash
cjpm build
cjpm run
```

Windows / Linux / macOS 无需任何额外环境变量；OHOS / iOS / Android 需先设置对应 SDK
环境变量（见 bin-reuse 项目 `cjpm.toml` 各 target 注释）。注意事项（cjc 版本匹配、
宏插件动态库、平台与产物对应等）详见 [`test/bin-reuse/README_zh.md`](./test/bin-reuse/README_zh.md)。

### 方式二（进阶）：从源码构建引擎库

需要修改引擎源码时，选择源码依赖构建：

```bash
# 在 three/ 目录下构建引擎（输出动态库）
cjpm build
```

> **并行编译提示**：由于引擎代码量较大，若选择自行编译，建议通过 `-j <N>` 参数启用并行编译以缩短构建时间，例如 `cjpm build -j 8`。

> **链接符号说明（跨平台）**：cjpm 将每个仓颉子包链接为独立动态库，第三方仓颉 FFI 包以
> 静态归档链入，需抑制其 mangled 符号的跨动态库重复导出、同时保持 C API 全局导出以收敛
> C 库全局状态（bgfx `g_ctx`、OpenAL context 等）单例。各平台控制文件均随仓库提供：
> Windows（MinGW）用 `libs/exclude.rsp`（ld.lld response file）；Linux/OHOS（ELF）用
> `libs/symbols_elf.map`（`--version-script`，第三方仓颉符号与 `_Z*` 标记为 local）；
> macOS（ld64）为两阶段命名空间，暂用默认配置。第三方依赖增减/升级（改 cjpm.toml
> dependencies 或 `cjpm update`）或 `libs/` 下 C/C++ 库重编译后，先构建一次再运行
> `python scripts/gen_exclude_rsp.py` 即可同时刷新两个文件
> （详见 [scripts/README_zh.md](./scripts/README_zh.md)）。

### 方式三：WebAssembly（wasm32-wasi）构建

three.cj 也可编译为 `wasm32-unknown-wasi` 目标（浏览器 WebGL2 / Node 宿主运行）。wasm 侧的原生依赖库与 `std.net` 由 three.cj-cxx 仓库的 wasm 产物包提供：先下载产物，再用 cjcj-wasm 工具链编译。

#### 1. 准备 cjcj-wasm 工具链

- 从 [cjcj releases](https://github.com/cjcj-dev/cjcj/releases) 下载 wasm 发行版（如 `cjcj-0.0.8-<os>-<arch>-wasm.tar.gz`），解压到任意目录（下称 `<CJCJ_WASM>`）；
- 按发行版自带的 `envsetup.sh` / `envsetup.bat` 设置 `CANGJIE_HOME=<CJCJ_WASM>` 与 `PATH`（至少包含 `bin`、`tools/bin`、`tools/lib`、`runtime/lib/<host>`、`lib/<host>`、`third_party/llvm/bin`、`third_party/python`）。

> 说明：cjcj-wasm 的 `wasm32-wasi` 目标未内置 `std.net`，由下述产物包中的 `std.net.cjo` + `libstd.net.a` 提供。

#### 2. 下载并解压 three.cj-cxx 的 wasm 产物包

到 [three.cj-cxx](https://github.com/YQ-RZJ/three.cj-cxx) 的 Actions 产物或 Release 下载 `native-libs-wasm-wasm32-wasi-release-static.zip`（`native-libs-wasm` workflow 在打 `v*` tag 时自动发布），解压后：

| 包内路径 | 放置位置 |
|---|---|
| `wasm/wasm32-wasi/release/static/*`（全部 `.a` 与 `std.net.cjo`，平铺无子目录） | `three/libs/` |
| `web-runtime/vendor/*`（`webgl.js`、`webwindow.js`、`webaudio.js`、`webnet.js`、`net_client.js`、`webnet_worker.js`、`emscripten_gl_module.js/.wasm`） | `three/web-runtime/vendor/` |

> 注意：wasm 静态库与 native 静态库同名（如 `libbgfx.a`），且统一放在 `libs/` 根目录（无 `stdshim/` 子目录，`std.net.cjo` 与 `libstd.net.a` 同在 `libs/` 根）。同一份 `libs/` 只能保存一套目标平台的库；如需同时保留 native 与 wasm 两套库，可为 wasm 单独建目录（如 `libs-wasm/`），把 `EXTEND_LIBS_PATH_WASM` 指向它，并同步修改测试工程 `cjpm.toml` 中 wasm target 的 `-L ../../../libs`。

#### 3. 设置环境变量

```powershell
# Windows（PowerShell）
$env:CANGJIE_HOME = "D:\path\to\cjcj-wasm"
$env:EXTEND_LIBS_PATH_WASM = "D:\path\to\three\libs"   # 引擎 cjpm.toml wasm target 的 -L
$env:CANGJIE_PATH = "D:\path\to\three\libs"            # 让 cjc 解析 import std.net.*（libs/std.net.cjo）
# $env:EXTEND_LINK_OPTION_WASM = ""                     # 可选：追加 wasm 链接选项
$env:cjHeapSize = "8GB"                                # 可选：引擎代码量大，增大编译堆
```

```bash
# Linux / macOS
export CANGJIE_HOME=/path/to/cjcj-wasm
export EXTEND_LIBS_PATH_WASM=/path/to/three/libs
export CANGJIE_PATH=/path/to/three/libs
```

> Windows 上编译时，引擎的宏包仍按宿主平台编译；如提示宿主侧库缺失，需按 native 构建的方式设置宿主变量（如 `EXTEND_LIBS_PATH_WIN_X64` 指向宿主静态库目录）。

#### 4. 编译引擎（wasm）

```bash
# 在 three.cj 根目录
cjpm build --target wasm32-unknown-wasi -j 8
```

产物位于 `target/wasm32-unknown-wasi/release/three/`（各子包 `.cjo` 与 `lib<包名>.a`），供测试/示例工程通过 `bin-dependencies` 引用。

#### 5. 编译应用 / 示例

`test/` 下的测试与示例工程均内置 `wasm32-unknown-wasi` target，以 `test/windows/boxshow` 为例：

```bash
cd test/windows/boxshow
cjpm build --target wasm32-unknown-wasi -j 8
```

产物为 `target/wasm32-unknown-wasi/release/bin/main.wasm`。

#### 6. 运行（浏览器）

threaded wasm 构建需要跨源隔离（COOP/COEP），请使用支持该响应头的静态服务器（`web-runtime/serve.py` 已内置，站点根为 `three.cj` 的上级目录）：

```bash
# 在 three.cj 根目录
python web-runtime/serve.py 8000
```

浏览器打开 `http://localhost:8000/<仓库目录名>/test/windows/boxshow/`（页面通过 `web-runtime/runtime.js` 加载 `main.wasm` 与 `web-runtime/vendor/` 下的宿主桥），不要用 `file://` 直接打开。运行契约、网络桥（HTTP fetch / WebSocket / Tracy）与能力差异详见 [`web-runtime/README.md`](./web-runtime/README.md)。

> wasm32-wasi 为能力有损构建：没有原始 TCP/UDP 监听（`SocketServer`/`SocketUdp`/`ReliableChannel` 不可用，`SocketClient` 经宿主 WebSocket 桥）、HTTP 经浏览器 fetch 桥、窗口/输入/音频经宿主 JS 桥，相关说明见对应源码注释。

### 进阶编译配置（源码构建时生效）

以下编译期环境变量作用于**源码构建**的引擎与业务代码；使用方式一（预构建产物）时，
引擎侧档位已由 CI 构建时固化在产物中，业务代码中的宏调用点仍按本节规则由自己的编译环境决定。

#### EXTEND_LIBS_PATH_<系统>_<架构>

**源码构建（方式二）的关键环境变量**：引擎 `cjpm.toml` 各 target 的 `link-option`
以 `-L ${EXTEND_LIBS_PATH_<系统>_<架构>}` 形式引用它作为原生静态库（bgfx/SDL3/OpenAL/
Jolt/Lua 5.5.1/OpenSSL/tracy 等）与符号控制文件（`exclude.rsp`/`symbols_elf.map`）的
**查找路径**。未设置（或路径下缺少对应 `.a` 文件）时链接阶段直接报找不到库，编译失败。

| 平台 | 变量 |
|------|------|
| Windows (MinGW) | `EXTEND_LIBS_PATH_WIN_X64` / `EXTEND_LIBS_PATH_WIN_ARM64` |
| Linux | `EXTEND_LIBS_PATH_LINUX_X64` / `EXTEND_LIBS_PATH_LINUX_ARM64` |
| macOS | `EXTEND_LIBS_PATH_MACOS_X64` / `EXTEND_LIBS_PATH_MACOS_ARM64` |
| OpenHarmony | `EXTEND_LIBS_PATH_OHOS_X64` / `EXTEND_LIBS_PATH_OHOS_ARM64` |
| iOS（真机/模拟器） | `EXTEND_LIBS_PATH_IOS_ARM64` / `EXTEND_LIBS_PATH_IOS_SIM_X64` / `EXTEND_LIBS_PATH_IOS_SIM_ARM64` |
| Android | `EXTEND_LIBS_PATH_ANDROID_X64` / `EXTEND_LIBS_PATH_ANDROID_ARM64` |

一般统一指向仓库的 `libs/` 目录（原生静态库与符号控制文件的存放处），例如：

```bash
# Windows（cmd，构建 x86_64-w64-mingw32 target 时）
set EXTEND_LIBS_PATH_WIN_X64=D:\path\to\three\libs

# Windows（PowerShell）
$env:EXTEND_LIBS_PATH_WIN_X64 = "D:\path\to\three\libs"

# Linux / macOS
export EXTEND_LIBS_PATH_LINUX_X64=/path/to/three/libs
```

> 注意：只有**以源码依赖方式**构建引擎（或构建引用引擎源码的子项目）才需要该变量；
> 使用方式一（预构建二进制产物）时依赖已并入 `three-deps.a`，无需任何此类变量。

#### THREE_LOG_LEVEL

引擎日志通过 `three.utils.log` 宏包（`@LogTrace/@LogDebug/@LogInfo/@LogWarn/@LogError/@LogWarnOnce`）
在**编译期**按日志档位生成代码：低档位下调用点（含参数求值、字符串插值）不生成任何指令，release 构建零日志开销。

档位由编译进程的环境变量 `THREE_LOG_LEVEL` 决定——宏包在 cjc 展开宏时（即业务代码编译期）
读取该环境变量并固化档位，默认 `off`（未设置或无法识别均按 `off` 处理，无法识别时编译期打印提示）：

```bash
# Windows（cmd）
set THREE_LOG_LEVEL=info

# Windows（PowerShell）
$env:THREE_LOG_LEVEL = "info"

# Linux / macOS
export THREE_LOG_LEVEL=info
```

可选档位（越靠后越详细）：`off < error < warn < info < debug < trace`。

**子项目自定义**：子项目构建时设置同名环境变量即可覆盖默认档位，例如开发期开启调试日志：

```bash
THREE_LOG_LEVEL=debug cjpm build
```

> 注意：档位在宏展开（编译期）时读取并烧入产物，与运行期环境无关；运行时再设置
> `THREE_LOG_LEVEL` 不会生效。修改档位后建议 `cjpm clean` 全量重建，确保所有调用点
> 按新档位重新展开。

#### THREE_PROFILER

性能剖析宏包（`three.profiler.macros`：`@Zone/@FrameMark/@FrameStart/@FrameEnd/@Plot/@PlotI64/@Message/@Fiber/@MemAlloc/@MemFree/@GpuZone/@LockTrack`）
在**编译期**按链路（link）生成剖析代码：未命中链路的调用点不生成任何指令，release 构建零剖析开销。

链路由编译进程的环境变量 `THREE_PROFILER` 决定——宏包在 cjc 展开宏时读取该环境变量并固化，
默认 `off`（未设置或无法识别均按 `off` 处理）：

```bash
# Windows（cmd）
set THREE_PROFILER=three.render

# Windows（PowerShell）
$env:THREE_PROFILER = "three.render"

# Linux / macOS
export THREE_PROFILER=three.render
```

取值规则（**段级前缀匹配**，按 `.` 分段；宏属性即链路，如 `@Zone[three.render.shadow]`）：

| 取值 | 效果 |
|------|------|
| `off` / 未设置 | 全部零侵入（默认） |
| `all` / `on` / `full` | 全部侵入 |
| `three` | 链路以 `three.` 开头的全部侵入 |
| `three.render` | 前缀为 `three.render` 段的侵入（`three.render.shadow` 命中，`three.renderer` 不命中） |
| `three.render,three.test` | 逗号分隔多链路，任一命中即侵入 |

运行时门面（`three.profiler` 包的 `ProfZone`/`ProfFrame`/`ProfPlot` 等直接 API 调用）不受该环境变量影响，
调用即侵入。剖析数据的查看端为 Tracy GUI（tracy4cj 仓库提供），profiler 采样与 GUI 连接由
`three.profiler.Sampling` / `ProfilerState` 控制。

无 GUI 环境（CI 等）可用 `scripts/tracy_receiver.py` 代替 GUI/Worker：它主动连接被测进程、落盘原始与
结构化产物，并直接产出热点统计（调用次数、耗时、P50/P95/P99）。详见
[`doc/references/zh-cn/profiler使用说明.md`](./doc/references/zh-cn/profiler使用说明.md) 第七节。

> 注意：与 `THREE_LOG_LEVEL` 一致，链路在宏展开（编译期）时读取并烧入产物，与运行期环境无关；
> 修改后建议 `cjpm clean` 全量重建。

### 运行测试案例

```bash
# Windows 渲染案例（以 boxshow 为例）
cd test/windows/boxshow
cjpm build
cjpm run
```

更多案例见 `test/windows/`、`test/general/` 与 `test/ohos/` 目录。

### 在项目中使用

**方式一（推荐）：二进制产物复用**——下载预构建产物置入 `libs/` 后，参考
[`test/bin-reuse/cjpm.toml`](./test/bin-reuse/cjpm.toml) 声明二进制模块与链接，例如
Windows (MinGW) target：

```toml
[target.x86_64-w64-mingw32]
  link-option = "-L libs -l:three-deps.a -lhid -luser32 -lgdi32 -lwinmm -limm32 -lole32 -loleaut32 -lversion -luuid -lsetupapi -lshell32 -ldinput8 -ld3d11 -ldxgi -ld3dcompiler -lavrt -ldsound -lws2_32 -lcrypt32 -ladvapi32 -lz -ldbghelp -lsecur32"
  [target.x86_64-w64-mingw32.bin-dependencies]
    path-option = [ "./libs/bgfx4cj", "./libs/fastjson", "./libs/httpclient4cj", "./libs/imgui4cj", "./libs/jolt4cj", "./libs/luajit4cj", "./libs/openalsoft4cj", "./libs/sdl4cj", "./libs/three", "./libs/tracy4cj" ]
```

在仓颉代码中导入（与源码依赖完全一致）：

```cangjie
import three.renderers.*      // 渲染（BgfxRenderer/BgfxRenderTarget）
import three.renderers.geometry.*  // 几何体
import three.renderers.materials.* // 材质
import three.renderers.cameras.*   // 相机
import three.renderers.lights.*    // 灯光
import three.scene.scenegraph.*    // 场景图（Scene/Group/Fog）
import three.scene.entity.*        // 实体（Mesh/Points/Line/Sprite...）
import three.core.math.*           // 数学工具
import three.window.*              // 窗口与输入（WindowEngine）
import three.resource.*            // 资源加载
import three.resource.pipeline.*   // 资源管线（AssetBundle/AssetManager/AssetCache）
import three.network.protocol.*    // 协议编解码（PacketWriter/PacketReader）
import three.network.transport.*   // 可靠传输（Connection/ReliableChannel）
import three.network.sync.*        // 同步模型（LockstepSession/SnapshotBuffer）
import three.physics.*             // 物理
import three.audio.*               // 音频
import three.script.*              // 脚本
import three.window.ui.*          // 即时模式 UI（ImGui 控件）
```

**方式二（进阶）：源码依赖**——需要修改引擎源码时，将引擎仓库作为 path 依赖引入：

```toml
[dependencies]
  [dependencies.three]
    path = "path/to/three"
    output-type = "static"
```

> 注意：源码依赖方式下，本项目 `cjpm.toml` 的 `link-option` 引用了
> `EXTEND_LIBS_PATH_*` 环境变量，使用前需配置其值为依赖文件的实际存放位置。
> 比如：`cmd: set EXTEND_LIBS_PATH_WIN_X64=/path/to/three/libs`

## 线程模型

引擎各子系统采用"独立系统线程 + 串行化调用"的统一线程模型，避免仓颉用户态线程（M:N）在系统线程间迁移带来的平台 API 约束：

| 子系统 | 线程模型 |
|--------|----------|
| `BgfxRenderer` | 全部 bgfx API 经 `_execBgfx` 串行化到专用渲染系统线程（`SThread`）执行 |
| `AudioContext` | 全部 OpenAL 调用串行化到音频系统线程 |
| `PhysicsWorld` | 物理后端调用经 `_execPhysics` 串行化到物理线程，渲染线程仅回读 transform 同步 |
| `WindowEngine` | SDL 主线程 API 固定在一个系统线程（事件泵），每窗口一条用户态泵线程（读固定事件快照 + 生命周期回调）；主循环每帧自动泵 `AssetManager`，在时间预算内分帧派发异步加载完成回调 |
| `Connection` / `ReliableChannel` | `connect()`/`bind()` 后各 spawn 一条收包线程（阻塞读帧 / `receiveFrom`），负责心跳回应、ack 回执与乱序缓存；`onMessage` 与连接状态回调统一在主循环 `update()` 派发，`send`/`update` 与收包线程并发安全 |
| `ShaderCompiler` | 运行时 shader 编译按需启动专用系统线程（`SThread`，自定义栈默认 8MB），单 worker 串行编译（glslang 非线程安全），经 `start()`/`restart()` 启停 |

## API 文档

项目[API](./doc/api/zh-cn/)

项目源码遵循统一的[文档注释书写标准](./doc/references/zh-cn/注释书写标准.md)（基于 cjdoc，中英双语），可通过 [cjdoc](https://gitcode.com/yq24w/cjdoc) 工具直接从源码提取生成 API 文档。

## 联系方式

![QQ群](https://24dim.com/other/qq%20group.png)
<a href="https://24dim.com/other/qq%20group.png"><img alt="QQ群" src="https://24dim.com/other/qq%20group.png" style="display: inline-block;" /></a>

> 注：由于使用的是外链，部分平台可能无法在线预览，请下载文件后本地浏览，或者点击加载异常图标尝试跳转浏览。

## 开源协议

本项目代码基于 [Apache 2.0](./LICENSE) 协议开源。

### 依赖项目许可

**注意**：本项目依赖的原生 C/C++ 库各自遵循其原始开源协议，使用时请遵守对应库的协议义务。依赖清单及协议如下：

| 原生 C/C++ 项目 | Git 仓库 | 协议 |
|------------------|----------|------|
| bgfx（渲染引擎，含 bimg 图像库、bx 基础库） | https://github.com/bkaradzic/bgfx | BSD 2-Clause |
| OpenAL Soft（音频） | https://github.com/kcat/openal-soft | LGPL-2.1-or-later |
| Jolt Physics（物理） | https://github.com/jrouwe/JoltPhysics | MIT |
| Lua 5.5.1（脚本） | https://www.lua.org/ | MIT |
| SDL3（窗口/输入） | https://github.com/libsdl-org/SDL | zlib |
| OpenSSL | https://github.com/openssl/openssl | Apache-2.0 |
| imgui | https://github.com/ocornut/imgui | MIT |
| Tracy Profiler（性能剖析） | https://github.com/wolfpld/tracy | BSD 3-Clause |

> 以上原生库通过对应的仓颉封装工程接入（`bgfx4cj` / `openalsoft4cj` / `jolt4cj` / `luajit4cj` / `sdl4cj` / `httpclient4cj`/`imgui4cj`/`tracy4cj`，封装层均为 MIT 协议）。另注：bgfx 附带的工具链（shaderc/geometryc 等）及第三方库（glslang、miniz、tinyexr 等）各有其独立协议，使用前请查阅对应项目源码目录下的 LICENSE。

## 参与贡献

欢迎大家提交 PR、Issue，欢迎大家参与任何形式的贡献！