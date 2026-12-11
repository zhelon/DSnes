package com.sebappz.dsnes

import android.content.Context
import android.hardware.input.InputManager
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.view.InputDevice
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * Lists game controllers (the built-in pad of a dual-screen handheld and
 * any Bluetooth/USB pad) and reports when one connects or disconnects.
 * Channel `com.sebappz.dsnes/input`: listGamepads -> [{id, name, vendorId,
 * productId, external}]; native -> Dart `gamepadsChanged`.
 */
class GamepadBridge(context: Context, private val channel: MethodChannel) :
    InputManager.InputDeviceListener {

    private val input = context.getSystemService(Context.INPUT_SERVICE) as InputManager

    init {
        input.registerInputDeviceListener(this, Handler(Looper.getMainLooper()))
    }

    fun handle(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "listGamepads" -> result.success(gamepads())
            else -> result.notImplemented()
        }
    }

    fun dispose() = input.unregisterInputDeviceListener(this)

    private fun gamepads(): List<Map<String, Any?>> = InputDevice.getDeviceIds().toList()
        .mapNotNull { InputDevice.getDevice(it) }
        .filter { d ->
            !d.isVirtual &&
                (d.sources and InputDevice.SOURCE_GAMEPAD == InputDevice.SOURCE_GAMEPAD ||
                    d.sources and InputDevice.SOURCE_JOYSTICK == InputDevice.SOURCE_JOYSTICK)
        }
        .map { d ->
            mapOf(
                "id" to d.id,
                "name" to d.name,
                "vendorId" to d.vendorId,
                "productId" to d.productId,
                "external" to if (Build.VERSION.SDK_INT >= 29) d.isExternal else null,
            )
        }

    private fun changed() = channel.invokeMethod("gamepadsChanged", null)

    override fun onInputDeviceAdded(deviceId: Int) = changed()
    override fun onInputDeviceRemoved(deviceId: Int) = changed()
    override fun onInputDeviceChanged(deviceId: Int) = changed()
}
