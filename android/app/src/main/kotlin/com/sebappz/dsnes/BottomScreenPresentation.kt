package com.sebappz.dsnes

import android.app.Presentation
import android.content.Context
import android.graphics.PixelFormat
import android.os.Build
import android.os.Bundle
import android.view.Display
import android.view.WindowManager
import io.flutter.embedding.android.FlutterView
import io.flutter.embedding.engine.FlutterEngine

/**
 * A window on the bottom display that hosts the bottom FlutterEngine.
 *
 * Both implementations use the same window flags (see docs/PLAN.md
 * "Focus and input" for device results):
 *  - FLAG_NOT_FOCUSABLE: never takes input focus, so key and gamepad events
 *    keep going to RetroArch on the top display. Touches still arrive.
 *  - FLAG_NOT_TOUCH_MODAL: touches outside go to the windows behind
 *    (implied by NOT_FOCUSABLE; explicit for clarity).
 *  - FLAG_KEEP_SCREEN_ON: the bottom screen should not dim mid-game.
 */
interface BottomWindow {
    fun visible(): Boolean
    fun show()
    fun dismiss()
    fun setOnDismissListener(listener: () -> Unit)
}

internal const val BOTTOM_WINDOW_FLAGS =
    WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
        WindowManager.LayoutParams.FLAG_NOT_TOUCH_MODAL or
        WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON

private fun attach(view: FlutterView, engine: FlutterEngine) {
    view.attachToFlutterEngine(engine)
    // No activity drives this engine's lifecycle: tell it to render.
    engine.lifecycleChannel.appIsResumed()
}

/**
 * Activity mode: a real [android.app.Presentation] owned by the activity.
 * Android hides it when the activity stops.
 */
class BottomScreenPresentation(
    context: Context,
    display: Display,
    private val engine: FlutterEngine,
) : Presentation(context, display), BottomWindow {

    private var flutterView: FlutterView? = null

    init {
        window?.addFlags(BOTTOM_WINDOW_FLAGS)
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        val view = FlutterView(context)
        setContentView(view)
        attach(view, engine)
        flutterView = view
    }

    override fun onStop() {
        flutterView?.detachFromFlutterEngine()
        flutterView = null
        super.onStop()
    }

    override fun visible(): Boolean = isShowing

    override fun setOnDismissListener(listener: () -> Unit) {
        super.setOnDismissListener { listener() }
    }
}

/**
 * Service mode: a TYPE_APPLICATION_OVERLAY window added straight to the
 * bottom display's WindowManager. A Presentation can't be used here: on
 * Android 11+ it builds a window context of type TYPE_PRESENTATION, and
 * switching it to the overlay type fails with "Window type mismatch"
 * (seen on the emulator). Needs "display over other apps".
 */
class BottomOverlayWindow(
    context: Context,
    display: Display,
    private val engine: FlutterEngine,
) : BottomWindow {

    private val windowContext: Context =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            context.createDisplayContext(display)
                .createWindowContext(WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY, null)
        } else {
            context.createDisplayContext(display)
        }
    private val wm = windowContext.getSystemService(WindowManager::class.java)
    private var view: FlutterView? = null
    private var onDismiss: (() -> Unit)? = null

    override fun visible(): Boolean = view != null

    override fun show() {
        if (view != null) return
        val v = FlutterView(windowContext)
        val lp = WindowManager.LayoutParams(
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.MATCH_PARENT,
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY,
            BOTTOM_WINDOW_FLAGS or WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.OPAQUE,
        )
        lp.title = "DSnes bottom screen"
        wm.addView(v, lp)
        attach(v, engine)
        view = v
    }

    override fun dismiss() {
        val v = view ?: return
        view = null
        v.detachFromFlutterEngine()
        wm.removeView(v)
        onDismiss?.invoke()
    }

    override fun setOnDismissListener(listener: () -> Unit) {
        onDismiss = listener
    }
}
