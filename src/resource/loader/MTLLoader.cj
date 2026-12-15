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
 * @file[zh-cn] MTLLoader Wavefront MTL 材质库加载器
 * @brief[zh-cn] Wavefront MTL 材质库加载器的仓颉侧实现
 * @explain[zh-cn] Wavefront MTL 材质库加载器：解析 newmtl/Ka/Kd/Ks/Ke/Ns/d/illum/map_Kd 等指令，生成 MaterialCreator（材质字典 + create(name) 创建入口），供 OBJLoader 使用。
 *
 * @file[en] MTLLoader  Wavefront MTL material library loader
 * @brief[en] Cangjie implementation of the Wavefront MTL material library loader
 * @explain[en] Wavefront MTL material library loader: parses newmtl/Ka/Kd/Ks/Ke/Ns/d/illum/map_Kd directives, generates MaterialCreator (material dictionary + create(name) entry), used by OBJLoader.
 */
package three.resource.loader

import three.renderers.buffer.*
import three.scene.objects.*
import three.core.time.*
import three.renderers.rendertarget.*
import three.core.event.*
import three.core._interfaces.ILoadResult
import three.renderers.materials.*
import three.renderers.textures.*
import three.core.math.*
import three.utils.log.*
import three.utils.log.macros.*
import std.collection.*
import std.fs.*
import std.io.*
import std.math.*

/**
 * @brief[zh-cn] MTL 加载器，加载 Wavefront MTL 格式的材质库
 * @explain[zh-cn] parse(text) 返回 MaterialCreator。
 *
 * @brief[en] MTL material definition loader
 * @explain[en] parse(text) returns MaterialCreator.
 *
 * @extends Loader
 */
public class MTLLoader <: Loader {
    /**
     * @brief[zh-cn] 材质选项（暂支持 None）
     *
     * @brief[en] Material options (only None is currently supported)
     */
    public var materialOptions: Option<HashMap<String, Any>>

    public init(manager: LoadingManager) {
        super(manager: manager)
        this.materialOptions = None
    }

    public init() {
        super()
        this.materialOptions = None
    }

    /**
     * @brief[zh-cn] 开始加载 MTL 文件
     * @explain[zh-cn] 加载 MTL 文件，使用 FileLoader 读取后调用 parse 解析
     * @param[zh-cn] url 材质文件路径
     * onLoad 加载完成回调，参数为 MaterialCreator
     * onProgress 进度回调
     * onError 错误回调
     *
     * @brief[en] Start loading MTL file
     * @explain[en] Loads MTL file, reads via FileLoader then calls parse
     * @param[en] url Material file path
     * onLoad Load complete callback, parameter is MaterialCreator
     * onProgress Progress callback
     * onError Error callback
     */
    public override func load(url: String, onLoad: (ILoadResult) -> Unit, onProgress: (Int64) -> Unit, onError: (String) -> Unit): Unit {
        try {
            this.manager.itemStart(url)
            let fullPath = if (this.path != "") { this.path + "/" + url } else { url }
            let filePath = Path(fullPath)
            let bytes = File.readFrom(filePath)
            let text = String.fromUtf8(bytes)
            let creator = this.parse(text, this.resourcePath)
            this.manager.itemEnd(url)
            onLoad(creator)
        } catch (e: Exception) {
            this.manager.itemError(url)
            onError(e.toString())
        }
    }

    /**
     * @brief[zh-cn] 解析 MTL 文本为 MaterialCreator
     * @explain[zh-cn] 解析 MTL 文本为 MaterialCreator。支持指令：newmtl（新材质）、Ka/Kd/Ks/Ke（环境/漫反射/镜面/自发光色）、Ns（高光指数）、d/Tr（透明度）、illum（光照模型）、map_Kd 等纹理映射。
     * @param[zh-cn] text MTL 文本内容
     * path 资源基础路径
     * @return[zh-cn] MaterialCreator
     *
     * @brief[en] Parse MTL text into MaterialCreator
     * @explain[en] Parses MTL text into MaterialCreator. Supports directives: newmtl (new material), Ka/Kd/Ks/Ke (ambient/diffuse/specular/emissive color), Ns (shininess), d/Tr (opacity), illum (illumination model), map_Kd and other texture maps.
     * @param[en] text MTL text content
     * path Resource base path
     * @return[en] MaterialCreator
     */
    public func parse(text: String, path: String): MaterialCreator {
        
        let lines = text.split("\n")
        var info = HashMap<String, Any>()
        let materialsInfo = HashMap<String, Any>()

        for (line0 in lines) {
            let line = line0.trimAscii()
            if (line.size == 0 || line.startsWith("#")) { continue }

            let pos = line.indexOf(" ")
            let key = if (pos.isSome()) { line[0..pos.getOrThrow()].toAsciiLower() } else { line.toAsciiLower() }
            let value = if (pos.isSome()) { line[(pos.getOrThrow() + 1)..].trimAscii() } else { "" }

            if (key == "newmtl") {
                
                info = HashMap<String, Any>()
                info.add("name", value)
                materialsInfo.add(value, info)
            } else {
                if (key == "ka" || key == "kd" || key == "ks" || key == "ke") {
                    
                    let parts = _splitWhitespace(value)
                    let color = Array<Float64>(3, { _ => 0.0 })
                    if (parts.size >= 1) { color[0] = _parseFloat(parts[0]) }
                    if (parts.size >= 2) { color[1] = _parseFloat(parts[1]) }
                    if (parts.size >= 3) { color[2] = _parseFloat(parts[2]) }
                    info.add(key, color)
                } else {
                    info.add(key, value)
                }
            }
        }

        
        let baseUrl = if (this.resourcePath != "") { this.resourcePath } else { path }
        let creator = MaterialCreator(baseUrl)
        creator.setCrossOrigin(this.crossOrigin)
        creator.setManager(this.manager)
        creator.setMaterials(materialsInfo)
        return creator
    }
}

/**
 * @brief[zh-cn] 材质创建器：持有 MTL 解析出的材质信息，按名称懒创建材质
 * @explain[zh-cn] 持有 MTL 解析出的材质信息，按名称懒创建材质
 *
 * @brief[en] Material creator: holds material info parsed from MTL, lazily creates materials by name
 * @explain[en] Holds material info parsed from MTL, lazily creates materials by name
 */
public class MaterialCreator <: ILoadResult {
    /**
     * @brief[zh-cn] 资源基础路径
     *
     * @brief[en] Base URL of the resources
     */
    public var baseUrl: String
    /**
     * @brief[zh-cn] 跨域设置
     *
     * @brief[en] Cross-origin setting
     */
    public var crossOrigin: String
    /**
     * @brief[zh-cn] 加载管理器
     *
     * @brief[en] Loading manager
     */
    public var manager: LoadingManager
    /**
     * @brief[zh-cn] 材质信息字典（name → info HashMap）
     *
     * @brief[en] Material info dictionary (name -> info HashMap)
     */
    public var materialsInfo: HashMap<String, Any>
    /**
     * @brief[zh-cn] 已创建材质缓存（name → Material）
     *
     * @brief[en] Cache of created materials (name -> Material)
     */
    public var materials: HashMap<String, Material>

    public init(baseUrl: String) {
        this.baseUrl = baseUrl
        this.crossOrigin = "anonymous"
        this.manager = LoadingManager()
        this.materialsInfo = HashMap<String, Any>()
        this.materials = HashMap<String, Material>()
    }

    /**
     * @brief[zh-cn] 设置跨域
     * @explain[zh-cn] 设置跨域值
     * @param[zh-cn] value 跨域值
     * @return[zh-cn] 自身引用
     *
     * @brief[en] Set cross-origin
     * @explain[en] Sets cross-origin value
     * @param[en] value Cross-origin value
     * @return[en] Self reference
     */
    public func setCrossOrigin(value: String): MaterialCreator {
        this.crossOrigin = value
        return this
    }

    /**
     * @brief[zh-cn] 设置加载管理器
     * @explain[zh-cn] 设置加载管理器
     * @param[zh-cn] value 加载管理器
     * @return[zh-cn] 自身引用
     *
     * @brief[en] Set loading manager
     * @explain[en] Sets loading manager
     * @param[en] value Loading manager
     * @return[en] Self reference
     */
    public func setManager(value: LoadingManager): MaterialCreator {
        this.manager = value
        return this
    }

    /**
     * @brief[zh-cn] 设置材质信息字典
     * @explain[zh-cn] 设置材质信息字典
     * @param[zh-cn] materialsInfo 材质信息字典
     * @return[zh-cn] 自身引用
     *
     * @brief[en] Set material info dictionary
     * @explain[en] Sets material info dictionary
     * @param[en] materialsInfo Material info dictionary
     * @return[en] Self reference
     */
    public func setMaterials(materialsInfo: HashMap<String, Any>): MaterialCreator {
        this.materialsInfo = materialsInfo
        return this
    }

    /**
     * @brief[zh-cn] 按名称创建材质（缓存复用）
     * @explain[zh-cn] 依据 MTL 指令创建材质：
     * - illum 0 → MeshBasicMaterial（Kd/map_Kd/map_Ka/map_d）
     * - illum 1 → MeshLambertMaterial（Kd/Ke/map_Kd/map_Ke）
     * - illum ≥ 2 → MeshPhongMaterial（Kd/Ks/Ns/d/map_Ks）；当存在 Phong 不支持的字段
     *   （map_Kd/map_Ka/map_d/map_Bump/bump/norm/map_Ke/Ke）时升级为 MeshStandardMaterial，
     *   并用 Ns 换算 roughness。
     * Ka（环境色）与 map_Ns（高光指数贴图）在当前材质类中无对应字段，解析后忽略；其余贴图指令按材质类型映射。
     * illum 原始值写入 material.userData["illum"]；贴图加载失败时保留材质并把错误写入日志，不丢弃整个材质。
     * @param[zh-cn] name 材质名
     * @return[zh-cn] Option<Material>，未找到返回 None
     *
     * @brief[en] Create material by name (cached)
     * @explain[en] Builds a material from MTL directives:
     * - illum 0 → MeshBasicMaterial (Kd/map_Kd/map_Ka/map_d)
     * - illum 1 → MeshLambertMaterial (Kd/Ke/map_Kd/map_Ke)
     * - illum ≥ 2 → MeshPhongMaterial (Kd/Ks/Ns/d/map_Ks); upgraded to MeshStandardMaterial when
     *   fields unsupported by Phong are present (map_Kd/map_Ka/map_d/map_Bump/bump/norm/map_Ke/Ke),
     *   converting Ns to roughness.
     * Ka (ambient color) and map_Ns (specular exponent map) have no matching material field in current
     * material classes and are ignored after parsing; other texture directives are mapped per material type.
     * The raw illum value is recorded in material.userData["illum"]; a failed texture load keeps the
     * material and logs the error instead of dropping it.
     * @param[en] name Material name
     * @return[en] Option<Material>, returns None if not found
     */
    public func create(name: String): Option<Material> {
        if (this.materials.contains(name)) {
            return Some(this.materials[name])
        }
        if (let Some(infoVal) <- this.materialsInfo.get(name)) {
            match (infoVal) {
                case info: HashMap<String, Any> =>
                    let kd = _mtlColor(info, "kd")
                    let ks = _mtlColor(info, "ks")
                    let ke = _mtlColor(info, "ke")
                    let opacity = _mtlOpacity(info)
                    let illum = Int64(_mtlFloat(info, "illum", 2.0))

                    let material: Material
                    if (illum == 0) {
                        let m = MeshBasicMaterial()
                        if (let Some(c) <- kd) { m.color = c }
                        if (let Some(t) <- this._loadTexture(info, "map_kd")) { m.map = Some(t) }
                        if (let Some(t) <- this._loadTexture(info, "map_ka")) { m.aoMap = Some(t) }
                        if (let Some(t) <- this._loadTexture(info, "map_d")) { m.alphaMap = Some(t) }
                        m.opacity = opacity
                        m.transparent = (opacity < 1.0)
                        material = m
                    } else if (illum == 1) {
                        let m = MeshLambertMaterial()
                        if (let Some(c) <- kd) { m.color = c }
                        if (let Some(c) <- ke) { m.emissive = c }
                        if (let Some(t) <- this._loadTexture(info, "map_kd")) { m.map = Some(t) }
                        if (let Some(t) <- this._loadTexture(info, "map_ke")) { m.emissiveMap = Some(t) }
                        m.opacity = opacity
                        m.transparent = (opacity < 1.0)
                        material = m
                    } else if (_mtlNeedsStandard(info, ke)) {
                        let m = MeshStandardMaterial()
                        if (let Some(c) <- kd) { m.color = c }
                        if (let Some(c) <- ke) { m.emissive = c }
                        m.metalness = 0.0
                        // Ns → roughness（MTL 高光指数近似换算；未声明时保持 PBR 默认）
                        if (info.contains("ns")) {
                            let ns = _mtlFloat(info, "ns", 30.0)
                            m.roughness = min(1.0, sqrt(2.0 / (ns + 2.0)))
                        }
                        if (let Some(t) <- this._loadTexture(info, "map_kd")) { m.map = Some(t) }
                        if (let Some(t) <- this._loadTexture(info, "map_ka")) { m.aoMap = Some(t) }
                        if (let Some(t) <- this._loadTexture(info, "map_d")) { m.alphaMap = Some(t) }
                        if (let Some(t) <- this._loadTexture(info, "map_ke")) { m.emissiveMap = Some(t) }
                        if (let Some(t) <- this._loadTexture(info, "norm")) { m.normalMap = Some(t) }
                        var bump: Option<Texture> = this._loadTexture(info, "map_bump")
                        if (bump.isNone()) { bump = this._loadTexture(info, "bump") }
                        if (let Some(t) <- bump) { m.bumpMap = Some(t) }
                        m.opacity = opacity
                        m.transparent = (opacity < 1.0)
                        material = m
                    } else {
                        let m = MeshPhongMaterial()
                        if (let Some(c) <- kd) { m.color = c }
                        if (let Some(c) <- ks) { m.specular = c }
                        if (info.contains("ns")) { m.shininess = _mtlFloat(info, "ns", 30.0) }
                        if (let Some(t) <- this._loadTexture(info, "map_ks")) { m.specularMap = Some(t) }
                        m.opacity = opacity
                        m.transparent = (opacity < 1.0)
                        material = m
                    }

                    material.name = name
                    // 原始 illum 记录到 userData：材质类的光照模型固定，供诊断/还原使用
                    if (!material.userData.contains("illum")) {
                        material.userData.add("illum", illum)
                    }
                    this.materials.add(name, material)
                    return Some(material)
                case _ => return None
            }
        } else {
            return None
        }
    }

    /**
     * @brief[zh-cn] 加载 MTL 贴图（相对 baseUrl 解析）
     * @explain[zh-cn] 使用 TextureLoader 读取并解码贴图；失败时记录日志并返回 None，保留材质。
     * @param[zh-cn] info 材质信息
     * key 贴图指令键（小写，如 map_kd）
     * @return[zh-cn] 加载成功的纹理，失败/未声明返回 None
     *
     * @brief[en] Load an MTL texture (resolved against baseUrl)
     * @explain[en] Uses TextureLoader to read and decode the texture; on failure logs and returns None,
     * keeping the material intact.
     * @param[en] info Material info
     * key Texture directive key (lowercase, e.g. map_kd)
     * @return[en] Loaded texture, or None if absent/failed
     */
    private func _loadTexture(info: HashMap<String, Any>, key: String): Option<Texture> {
        let relOpt = info.get(key)
        if (relOpt.isNone()) { return None }
        let rel = match (relOpt.getOrThrow()) {
            case s: String => s.trimAscii()
            case _ => ""
        }
        if (rel == "") { return None }
        let slot = _MtlTextureSlot()
        let loader = TextureLoader(this.manager)
        loader.setCrossOrigin(this.crossOrigin)
        loader.setPath(this.baseUrl)
        loader.load(rel, { res =>
            match (res) {
                case t: Texture => slot.texture = Some(t)
                case _ => ()
            }
        }, { _ => () }, { e => slot.error = e })
        if (slot.error != "") {
            @LogError(["MTLLoader", "failed to load texture '" + rel + "': " + slot.error])
        }
        return slot.texture
    }
}

/**
 * @brief[zh-cn] MTL 贴图加载结果槽（lambda 不能捕获可变局部变量）
 *
 * @brief[en] MTL texture load result slot (lambdas cannot capture mutable locals)
 */
internal class _MtlTextureSlot {
    public var texture: Option<Texture> = None
    public var error: String = ""
}

// 读取 MTL 颜色（parse 阶段已把 Ka/Kd/Ks/Ke 规整为 Array<Float64>(3)）
internal func _mtlColor(info: HashMap<String, Any>, key: String): Option<Color> {
    let vOpt = info.get(key)
    if (vOpt.isNone()) { return None }
    match (vOpt.getOrThrow()) {
        case arr: Array<Float64> =>
            if (arr.size >= 3) { return Some(Color(arr[0], arr[1], arr[2])) }
            if (arr.size == 1) { return Some(Color(arr[0], arr[0], arr[0])) }
            return None
        case _ => return None
    }
}

// 读取 MTL 浮点值（parse 阶段非颜色指令以字符串保存）
internal func _mtlFloat(info: HashMap<String, Any>, key: String, defaultVal: Float64): Float64 {
    let vOpt = info.get(key)
    if (vOpt.isNone()) { return defaultVal }
    match (vOpt.getOrThrow()) {
        case s: String => return _parseFloat(s)
        case f: Float64 => return f
        case i: Int64 => return Float64(i)
        case _ => return defaultVal
    }
}

// d 优先，其次 Tr（1 - Tr）
internal func _mtlOpacity(info: HashMap<String, Any>): Float64 {
    if (info.contains("d")) { return _mtlFloat(info, "d", 1.0) }
    if (info.contains("tr")) { return 1.0 - _mtlFloat(info, "tr", 0.0) }
    return 1.0
}

// 判断是否需要 MeshStandardMaterial：Phong 缺少贴图/自发光字段
internal func _mtlNeedsStandard(info: HashMap<String, Any>, ke: Option<Color>): Bool {
    if (ke.isSome()) { return true }
    for (key in ["map_kd", "map_ka", "map_d", "map_ke", "map_bump", "bump", "norm"]) {
        if (info.contains(key)) { return true }
    }
    return false
}
