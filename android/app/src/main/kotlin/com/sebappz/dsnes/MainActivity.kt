package com.sebappz.dsnes

import android.content.Intent
import android.net.Uri
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** Top screen. Bridges Dart's DisplayBridge to [BottomScreenController]. */
class MainActivity : FlutterActivity() {

    private lateinit var library: LibraryBridge
    private var gamepads: GamepadBridge? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        library = LibraryBridge(this)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sebappz.dsnes/library")
            .setMethodCallHandler(library::handle)
        val inputChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sebappz.dsnes/input")
        gamepads?.dispose()
        gamepads = GamepadBridge(applicationContext, inputChannel).also {
            inputChannel.setMethodCallHandler(it::handle)
        }
        val secrets = SecretStore(applicationContext)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sebappz.dsnes/secrets")
            .setMethodCallHandler(secrets::handle)
        val channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.sebappz.dsnes/display")
        BottomScreenController.mainChannel = channel
        channel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getDisplays" -> result.success(BottomScreenController.describeDisplays(this))
                "isBottomShowing" -> result.success(BottomScreenController.isShowing)
                "canDrawOverlays" -> result.success(Settings.canDrawOverlays(this))
                "requestOverlayPermission" -> {
                    startActivity(
                        Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName"),
                        ),
                    )
                    result.success(null)
                }
                "showBottom" -> {
                    call.argument<String>("config")?.let { BottomScreenController.lastConfig = it }
                    val error = if (call.argument<String>("mode") == "activity") {
                        BottomScreenController.show(this, overlay = false)
                    } else if (!Settings.canDrawOverlays(this)) {
                        "overlay_permission_needed"
                    } else if (BottomScreenController.findBottomDisplay(this) == null) {
                        "no_secondary_display"
                    } else {
                        BottomScreenService.start(
                            this,
                            call.argument<String>("notificationTitle") ?: "",
                            call.argument<String>("notificationText") ?: "",
                        )
                        null
                    }
                    if (error == null) result.success(null) else result.error(error, null, null)
                }
                "hideBottom" -> {
                    BottomScreenService.stop(this)
                    BottomScreenController.hide()
                    result.success(null)
                }
                "sendConfig" -> {
                    call.argument<String>("config")?.let { BottomScreenController.sendConfig(it) }
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }
    }

    @Deprecated("Activity result API is not used to keep FlutterActivity as is")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (requestCode == LibraryBridge.REQUEST_PICK_FOLDER) {
            library.onPickResult(resultCode, data)
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        gamepads?.dispose()
        gamepads = null
        BottomScreenController.hideIfHostedBy(this)
        super.onDestroy()
    }

    override fun cleanUpFlutterEngine(flutterEngine: FlutterEngine) {
        BottomScreenController.mainChannel = null
        super.cleanUpFlutterEngine(flutterEngine)
    }
}
