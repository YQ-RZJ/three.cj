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
 * @file[zh-cn] AudioLoader 音频文件加载器
 * @brief[zh-cn] 使用 miniaudio 解码音频文件为 PCM 数据
 * @explain[zh-cn] 通用做法是使用 Web Audio API 的 decodeAudioData 解码，本引擎使用 miniaudio 的 ma_decode_file_cj 解码为 16-bit PCM。解码后创建 AudioBuffer（封装 OpenAL Buffer），可直接传给 Audio/PositionalAudio。
 *
 * @file[en] AudioLoader  Audio file loader
 * @brief[en] Decodes audio files to PCM data using miniaudio
 * @explain[en] The common approach uses Web Audio API's decodeAudioData for decoding, while this engine uses miniaudio's ma_decode_file_cj to decode to 16-bit PCM. After decoding, creates AudioBuffer (wrapping OpenAL Buffer) that can be passed to Audio/PositionalAudio.
 */
package three.resource.loader

import three.core._interfaces.ILoadResult
import three.audio.source.AudioBuffer
import three.profiler.*
import three.profiler.macros.*
import three._vendor.openalsoft4cj.miniaudio.*
import three._vendor.openalsoft4cj.al.*
import three.network.http.*
import std.io.*

@When[os == "WASI"]
private let _AUDIO_LOAD_FROM_WEB = true

@When[os != "WASI"]
private let _AUDIO_LOAD_FROM_WEB = false

/**
 * @brief[zh-cn] 音频文件加载器
 * @explain[zh-cn] 音频文件加载器，继承 Loader。使用 miniaudio 解码本地音频文件（mp3/flac/ogg/wav 等），创建 AudioBuffer 实例（封装 OpenAL Buffer）。
 *
 * @brief[en] Audio file loader
 * @explain[en] Audio file loader, extends Loader. Uses miniaudio to decode local audio files (mp3/flac/ogg/wav etc.), creating AudioBuffer instances (wrapping OpenAL Buffer).
 */
public class AudioLoader <: Loader {

    public init(manager: LoadingManager) {
        super(manager: manager)
    }

    public init() {
        super()
    }

    /**
     * @param[zh-cn] url 音频文件路径（本地路径）
     * @return[zh-cn] 解码后的 AudioBuffer 实例
     * @throws[zh-cn] Exception 文件解码失败时抛出异常
     *
     * @param[en] url Audio file path (local path)
     * @return[en] Decoded AudioBuffer instance
     *
     * 加载音频文件并创建 AudioBuffer，使用 miniaudio 将音频文件解码为 16-bit PCM，然后创建 OpenAL Buffer。
     * 支持 mp3、flac、ogg、wav 等格式。
     * @throws[en] Exception Thrown when file decoding fails
     */
    public func load(url: String): AudioBuffer {
        var resolvedUrl = url
        if (this.path != "") {
            resolvedUrl = this.path + resolvedUrl
        }
        resolvedUrl = this.manager.resolveURL(resolvedUrl)

        this.manager.itemStart(resolvedUrl)

        let buffer = if (_AUDIO_LOAD_FROM_WEB) {
            _loadWebAudio(resolvedUrl)
        } else {
            _decodeFile(resolvedUrl)
        }

        this.manager.itemEnd(resolvedUrl)
        return buffer
    }

    /**
     * 带回调的加载方式
     */
    public override func load(url: String, onLoad: (ILoadResult) -> Unit, onProgress: (Int64) -> Unit, onError: (String) -> Unit): Unit {
        try {
            let buffer = this.load(url)
            onLoad(buffer)
        } catch (e: Exception) {
            onError(e.toString())
        }
    }

    /**
     * WASI: fetch encoded audio through the host HTTP bridge, then decode it
     * entirely in memory with miniaudio. The resulting AudioBuffer keeps the
     * same OpenAL-facing contract as the native file path.
     */
    private func _loadWebAudio(url: String): AudioBuffer {
        let resp = NetworkHttp.execute(HttpRequest.get(url))
        if (!resp.isSuccess) {
            throw Exception("AudioLoader: fetch failed (${resp.code}) for ${url}")
        }
        match (resp.bodyBytes) {
            case Some(bytes) =>
                if (bytes.size == 0) {
                    throw Exception("AudioLoader: fetched empty audio: ${url}")
                }
                return this.loadFromBytes(bytes)
            case None =>
                throw Exception("AudioLoader: no binary body for ${url}")
        }
    }

    /**
     * @param[zh-cn] data 音频文件的完整字节数据
     * @return[zh-cn] 解码后的 AudioBuffer 实例
     * @throws[zh-cn] Exception 解码失败时抛出异常
     *
     * @param[en] data Complete byte data of the audio file
     * @return[en] Decoded AudioBuffer instance
     *
     * 从内存字节数组加载音频并创建 AudioBuffer
     * 使用 miniaudio 的 ma_decode_memory_cj 解码（支持 mp3/flac/ogg/wav 等）。
     *
     * 用途：OHOS 平台 rawfile 资源不能通过文件系统路径访问（FileIo.access 失败），
     * 需经 resourceManager.getRawFileContent 拿到字节后走内存解码；
     * 桌面平台亦可传 File.readFrom 读出的字节。
     * @throws[en] Exception Thrown when decoding fails
     */
    @Zone[three.resource.loader.AudioLoader.loadFromBytes, name=audioLoadFromBytes]
    public func loadFromBytes(data: Array<UInt8>): AudioBuffer {
        if (data.size == 0) {
            throw Exception("AudioLoader: 空音频数据")
        }
        // 将字节数组拷贝到 C 堆内存（miniaudio 从内存解码需要稳定指针）
        let pData = unsafe { LibC.malloc<UInt8>(count: Int64(data.size)) }
        unsafe {
            for (i in 0..data.size) {
                (pData + i).write(data[i])
            }
        }

        // 使用 miniaudio API 创建解码配置（输出 s16 交错 PCM，声道/采样率跟随源文件）
        let config = ma_decoder_config_init_cj(MaFormat.S16.value(), 0u32, 0u32)
        let cfgPtr = unsafe { LibC.malloc<MaDecoderConfig>() }
        unsafe { cfgPtr.write(config) }

        let frameCount = unsafe { LibC.malloc<UInt64>() }
        let pcmPtr = unsafe { LibC.malloc<CPointer<Unit>>() }
        unsafe {
            pcmPtr.write(CPointer<Unit>())
        }

        let result = ma_decode_memory_cj(CPointer<Unit>(pData), UInt64(data.size),
            CPointer<Unit>(cfgPtr), frameCount, pcmPtr)

        let frames = unsafe { frameCount.read() }
        let pcm = unsafe { pcmPtr.read() }

        // 从配置结构体读回实际格式（miniaudio 在解码后会回填 channels/sampleRate）
        let finalCfg = unsafe { cfgPtr.read() }
        let channels = finalCfg.channels
        let sampleRate = finalCfg.sampleRate

        // 释放临时内存
        unsafe {
            LibC.free(pData)
            LibC.free(cfgPtr)
            LibC.free(frameCount)
            LibC.free(pcmPtr)
        }

        if (result != MaResult.Success.value()) {
            // 解码失败时 miniaudio 可能已分配部分 PCM 缓冲，必须回收
            if (!pcm.isNull()) {
                ma_free_cj(pcm, CPointer<Unit>())
            }
            throw Exception("AudioLoader: 解码音频数据失败, 错误码=${result.toString()}")
        }

        if (channels == 0u32 || sampleRate == 0u32 || frames == 0u64) {
            // PCM 数据无效时释放
            ma_free_cj(pcm, CPointer<Unit>())
            throw Exception("AudioLoader: 解码结果无效 (channels=${channels.toString()}, sampleRate=${sampleRate.toString()}, frames=${frames.toString()})")
        }

        // 创建 AudioBuffer（内部会调用 alGenBuffers + alBufferData 拷贝数据）
        let audioBuffer = AudioBuffer.create(Box(pcm), frames, channels, sampleRate)

        // alBufferData 已拷贝数据，释放 miniaudio 的解码缓冲
        ma_free_cj(pcm, CPointer<Unit>())

        return audioBuffer
    }

    /**
     * @param[zh-cn] filePath 音频文件路径
     * @return[zh-cn] AudioBuffer 实例
     *
     * @param[en] filePath Audio file path
     * @return[en] AudioBuffer instance
     *
     * 解码音频文件为 16-bit PCM 并创建 AudioBuffer
     * 使用 miniaudio 的 ma_decode_file_cj 一次性解码整个文件。
     */
    @Zone[three.resource.loader.AudioLoader.decodeFile, name=audioDecodeFile]
    private func _decodeFile(filePath: String): AudioBuffer {
        // 将仓颉字符串转为 CString
        let pathCs = unsafe { LibC.mallocCString(filePath) }

        // 使用 miniaudio API 创建解码配置（输出 s16 交错 PCM，声道/采样率跟随源文件）
        let config = ma_decoder_config_init_cj(MaFormat.S16.value(), 0u32, 0u32)
        let cfgPtr = unsafe { LibC.malloc<MaDecoderConfig>() }
        unsafe { cfgPtr.write(config) }

        let frameCount = unsafe { LibC.malloc<UInt64>() }
        let pcmPtr = unsafe { LibC.malloc<CPointer<Unit>>() }
        unsafe {
            pcmPtr.write(CPointer<Unit>())
        }

        let result = ma_decode_file_cj(pathCs, CPointer<Unit>(cfgPtr), frameCount, pcmPtr)

        let frames = unsafe { frameCount.read() }
        let pcm = unsafe { pcmPtr.read() }

        // 从配置结构体读回实际格式（miniaudio 在解码后会回填 channels/sampleRate）
        let finalCfg = unsafe { cfgPtr.read() }
        let channels = finalCfg.channels
        let sampleRate = finalCfg.sampleRate

        // 释放临时内存
        unsafe {
            LibC.free(pathCs)
            LibC.free(cfgPtr)
            LibC.free(frameCount)
            LibC.free(pcmPtr)
        }

        if (result != MaResult.Success.value()) {
            // 解码失败时 miniaudio 可能已分配部分 PCM 缓冲，必须回收
            if (!pcm.isNull()) {
                ma_free_cj(pcm, CPointer<Unit>())
            }
            throw Exception("AudioLoader: 解码音频文件失败: ${filePath}, 错误码=${result.toString()}")
        }

        if (channels == 0u32 || sampleRate == 0u32 || frames == 0u64) {
            // PCM 数据无效时释放
            ma_free_cj(pcm, CPointer<Unit>())
            throw Exception("AudioLoader: 解码结果无效 (channels=${channels.toString()}, sampleRate=${sampleRate.toString()}, frames=${frames.toString()}): ${filePath}")
        }

        // 创建 AudioBuffer（内部会调用 alGenBuffers + alBufferData 拷贝数据）
        let audioBuffer = AudioBuffer.create(Box(pcm), frames, channels, sampleRate)

        // alBufferData 已拷贝数据，释放 miniaudio 的解码缓冲
        ma_free_cj(pcm, CPointer<Unit>())

        return audioBuffer
    }
}
