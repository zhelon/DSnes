package com.sebappz.dsnes

import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The in-app emulator as seen by the bottom screen: what is running and its
 * work RAM. Answers `com.sebappz.dsnes/emu` on the bottom engine (see
 * `InAppEmuSource` in Dart). The emulator itself runs in [EmulatorActivity].
 */
object EmuNative {
    init {
        System.loadLibrary("dsnes_emu")
    }

    /** ROM file name without extension, like RetroArch's GET_STATUS name. */
    @Volatile var gameName: String? = null
    @Volatile var crc32: Long? = null

    /** 0 idle, 1 playing, 2 paused. */
    @JvmStatic external fun nativeState(): Int
    @JvmStatic external fun nativeReadWram(offset: Int, length: Int): ByteArray?
    /** RGBA bytes of a rectangle of the last frame, in SNES base pixels. */
    @JvmStatic external fun nativeReadFrame(x: Int, y: Int, w: Int, h: Int): ByteArray?

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "status" -> {
                val state = nativeState()
                result.success(
                    mapOf(
                        "state" to state,
                        "gameName" to if (state == 0) null else gameName,
                        "crc32" to if (state == 0) null else crc32,
                    ),
                )
            }
            "readWram" -> {
                val offset = call.argument<Int>("offset") ?: return result.error("bad_args", null, null)
                val length = call.argument<Int>("length") ?: return result.error("bad_args", null, null)
                result.success(nativeReadWram(offset, length))
            }
            "readFrame" -> {
                val x = call.argument<Int>("x") ?: return result.error("bad_args", null, null)
                val y = call.argument<Int>("y") ?: return result.error("bad_args", null, null)
                val w = call.argument<Int>("w") ?: return result.error("bad_args", null, null)
                val h = call.argument<Int>("h") ?: return result.error("bad_args", null, null)
                result.success(nativeReadFrame(x, y, w, h))
            }
            else -> result.notImplemented()
        }
    }
}
