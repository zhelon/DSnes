package com.sebappz.dsnes

import android.content.Context
import android.graphics.Color
import android.graphics.Rect
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Bundle
import android.text.InputType
import android.util.TypedValue
import android.view.Gravity
import android.view.ViewGroup
import android.view.inputmethod.InputMethodManager
import android.widget.EditText
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView

/**
 * Cheats page of the pause menu ([EmulatorMenu]): the running game's codes,
 * switched on or off with the gamepad or by touch, and a form to add one
 * with the system keyboard. It serves phones, whose screen has no room for
 * the bottom screen's Cheats tab, and works the same on two screens.
 *
 * The list lives in [CheatStore]; every change is applied at once
 * ([EmuNative.applyCheats]) and the bottom screen reloads its tab.
 * Texts come translated from Dart ([texts]), with English fallbacks.
 */
class EmulatorCheats(
    context: Context,
    private val texts: Bundle?,
) : FrameLayout(context) {

    companion object {
        private const val BG = 0xCC000000.toInt()
        private const val SURFACE = 0xFF221F27.toInt()
        private const val FIELD = 0xFF2D2A34.toInt()
        private const val EDGE = 0xFF3F3B48.toInt()
        private const val PURPLE = 0xFF6C5FD3.toInt()
        private const val LAVENDER = 0xFFB2ABE8.toInt()
        private const val TEXT = 0xFFF1F0F5.toInt()
        private const val MUTED = 0xFF9D99A8.toInt()
        private const val ERROR = 0xFFFF8A80.toInt()
    }

    private fun t(key: String, fallback: String) = texts?.getString(key)?.takeIf { it.isNotBlank() } ?: fallback
    private fun dp(v: Float) = TypedValue.applyDimension(TypedValue.COMPLEX_UNIT_DIP, v, resources.displayMetrics)
    private fun rounded(color: Int, radius: Float, stroke: Int? = null) = GradientDrawable().apply {
        setColor(color)
        cornerRadius = dp(radius)
        stroke?.let { setStroke(dp(1f).toInt(), it) }
    }

    private var game: String? = null
    private var entries = emptyList<CheatStore.Entry>()

    /** Row 0 is "Add code", then one row per cheat. */
    private var index = 0
    private val list: LinearLayout
    private val scroll: ScrollView
    private val rows = mutableListOf<ViewGroup>()
    private val empty: TextView

    private val form: FrameLayout
    private val nameField: EditText
    private val codeField: EditText
    private val formHelp: TextView
    private val formScroll: ScrollView

    init {
        setBackgroundColor(BG)
        isClickable = true
        visibility = GONE

        val card = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            background = rounded(SURFACE, 20f, EDGE)
            val p = dp(24f).toInt()
            setPadding(p, p, p, p)
        }
        card.addView(TextView(context).apply {
            text = t("cheats_title", "Cheats")
            setTextColor(TEXT)
            textSize = 22f
            typeface = Typeface.DEFAULT_BOLD
        })
        list = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
        card.addView(list, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            topMargin = dp(12f).toInt()
        })
        empty = TextView(context).apply {
            text = t("cheats_menu_empty", "No cheats yet. Add a Game Genie or Pro Action Replay code.")
            setTextColor(MUTED)
            textSize = 15f
            setPadding(dp(18f).toInt(), dp(8f).toInt(), dp(18f).toInt(), 0)
        }
        card.addView(empty)
        card.addView(TextView(context).apply {
            text = t("cheats_menu_hint", "A switch on / off  ·  B back")
            setTextColor(MUTED)
            textSize = 13f
            gravity = Gravity.CENTER
            setPadding(0, dp(14f).toInt(), 0, 0)
        })
        scroll = ScrollView(context).apply {
            isVerticalScrollBarEnabled = false
            addView(card)
        }
        addView(scroll, LayoutParams(dp(460f).toInt(), ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.CENTER))

        // Add form: on top, so the keyboard does not cover it.
        form = FrameLayout(context).apply {
            setBackgroundColor(BG)
            isClickable = true
            visibility = GONE
        }
        val formCard = LinearLayout(context).apply {
            orientation = LinearLayout.VERTICAL
            background = rounded(SURFACE, 20f, EDGE)
            val p = dp(20f).toInt()
            setPadding(p, p, p, p)
        }
        formCard.addView(TextView(context).apply {
            text = t("cheats_add_code", "Add code")
            setTextColor(TEXT)
            textSize = 20f
            typeface = Typeface.DEFAULT_BOLD
        })
        nameField = field(t("cheats_name", "Name"), InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_SENTENCES)
        codeField = field(
            t("cheats_code", "Code"),
            InputType.TYPE_CLASS_TEXT or InputType.TYPE_TEXT_FLAG_CAP_CHARACTERS or
                InputType.TYPE_TEXT_VARIATION_VISIBLE_PASSWORD or InputType.TYPE_TEXT_FLAG_NO_SUGGESTIONS,
        ).apply { typeface = Typeface.MONOSPACE }
        val fieldParams = { LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { topMargin = dp(12f).toInt() } }
        formCard.addView(nameField, fieldParams())
        formCard.addView(codeField, fieldParams())
        formHelp = TextView(context).apply {
            textSize = 13f
            setPadding(dp(4f).toInt(), dp(6f).toInt(), dp(4f).toInt(), 0)
        }
        formCard.addView(formHelp)
        val buttons = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.END
        }
        buttons.addView(button(t("cancel", "Cancel"), primary = false) { closeForm() })
        buttons.addView(button(t("save", "Save"), primary = true) { save() }, LinearLayout.LayoutParams(
            ViewGroup.LayoutParams.WRAP_CONTENT, ViewGroup.LayoutParams.WRAP_CONTENT,
        ).apply { marginStart = dp(8f).toInt() })
        formCard.addView(buttons, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply {
            topMargin = dp(14f).toInt()
        })
        formScroll = ScrollView(context).apply { addView(formCard) }
        form.addView(formScroll, LayoutParams(
            dp(460f).toInt(), ViewGroup.LayoutParams.WRAP_CONTENT, Gravity.TOP or Gravity.CENTER_HORIZONTAL,
        ).apply { topMargin = dp(16f).toInt() })
        addView(form, LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.MATCH_PARENT))
    }

    /** Cards are 460 dp wide, less on a narrow screen such as an upright phone. */
    override fun onSizeChanged(w: Int, h: Int, oldw: Int, oldh: Int) {
        super.onSizeChanged(w, h, oldw, oldh)
        val width = minOf(dp(460f).toInt(), w - dp(24f).toInt())
        // After this layout pass: changing a child's size inside it would be lost.
        post {
            listOf(scroll, formScroll).forEach { v ->
                if (v.layoutParams.width != width) {
                    v.layoutParams = v.layoutParams.apply { this.width = width }
                }
            }
        }
    }

    private fun field(hint: String, type: Int) = EditText(context).apply {
        this.hint = hint
        inputType = type
        isSingleLine = true
        setTextColor(TEXT)
        setHintTextColor(MUTED)
        textSize = 17f
        background = rounded(FIELD, 12f, EDGE)
        val p = dp(12f).toInt()
        setPadding(p, p, p, p)
    }

    private fun button(label: String, primary: Boolean, onClick: () -> Unit) = TextView(context).apply {
        text = label
        textSize = 16f
        typeface = Typeface.DEFAULT_BOLD
        setTextColor(if (primary) Color.WHITE else LAVENDER)
        background = if (primary) rounded(PURPLE, 100f) else null
        val h = dp(20f).toInt()
        val v = dp(10f).toInt()
        setPadding(h, v, h, v)
        setOnClickListener { onClick() }
    }

    val isOpen get() = visibility == VISIBLE

    /** The add form is open: keys go to its text fields. */
    val isTyping get() = isOpen && form.visibility == VISIBLE

    fun open() {
        game = EmuNative.cheatGame
        index = 0
        form.visibility = GONE
        reload()
        visibility = VISIBLE
    }

    /** B / back: closes the form, else the page. Returns false when the page was already closed. */
    fun back(): Boolean {
        if (!isOpen) return false
        if (isTyping) closeForm() else visibility = GONE
        return true
    }

    fun move(delta: Int) {
        if (isTyping) return
        val n = entries.size + 1
        index = (index + delta + n) % n
        refresh()
    }

    fun activate() {
        if (isTyping) return
        if (index == 0) openForm() else toggle(index - 1)
    }

    private fun reload() {
        val g = game
        entries = if (g == null) emptyList() else CheatStore.entries(CheatStore.read(context, g))
        index = index.coerceIn(0, entries.size)
        rows.clear()
        list.removeAllViews()
        rows += row(t("cheats_add_code", "Add code"), null, null) { index = 0; activate() }
        entries.forEachIndexed { i, e ->
            rows += row(e.name.ifEmpty { e.code }, e.code.takeIf { e.name.isNotEmpty() }, e.enabled) {
                index = i + 1
                activate()
            }
        }
        rows.forEach { list.addView(it, LinearLayout.LayoutParams(ViewGroup.LayoutParams.MATCH_PARENT, ViewGroup.LayoutParams.WRAP_CONTENT).apply { topMargin = dp(4f).toInt() }) }
        empty.visibility = if (entries.isEmpty()) VISIBLE else GONE
        refresh()
    }

    private fun row(title: String, subtitle: String?, enabled: Boolean?, onClick: () -> Unit): ViewGroup {
        val row = LinearLayout(context).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            val h = dp(18f).toInt()
            val v = dp(8f).toInt()
            setPadding(h, v, h / 2, v)
            setOnClickListener { onClick() }
        }
        val texts = LinearLayout(context).apply { orientation = LinearLayout.VERTICAL }
        texts.addView(TextView(context).apply {
            text = if (enabled == null) "+  $title" else title
            textSize = 18f
            typeface = Typeface.DEFAULT_BOLD
            maxLines = 2
        })
        if (subtitle != null) {
            texts.addView(TextView(context).apply {
                text = subtitle
                textSize = 13f
                typeface = Typeface.MONOSPACE
                maxLines = 2
            })
        }
        row.addView(texts, LinearLayout.LayoutParams(0, ViewGroup.LayoutParams.WRAP_CONTENT, 1f))
        if (enabled != null) {
            // Drawn here: the platform Switch of this theme shows text instead.
            val track = FrameLayout(context).apply {
                background = rounded(if (enabled) LAVENDER else EDGE, 100f)
            }
            track.addView(android.view.View(context).apply {
                background = GradientDrawable().apply {
                    shape = GradientDrawable.OVAL
                    setColor(if (enabled) PURPLE else MUTED)
                }
            }, LayoutParams(dp(20f).toInt(), dp(20f).toInt(), Gravity.CENTER_VERTICAL or if (enabled) Gravity.END else Gravity.START).apply {
                val m = dp(4f).toInt()
                setMargins(m, 0, m, 0)
            })
            row.addView(track, LinearLayout.LayoutParams(dp(48f).toInt(), dp(28f).toInt()).apply {
                marginStart = dp(12f).toInt()
                marginEnd = dp(6f).toInt()
            })
        }
        return row
    }

    private fun refresh() {
        rows.forEachIndexed { i, row ->
            val selected = i == index
            row.background = if (selected) rounded(PURPLE, 18f) else null
            val texts = row.getChildAt(0) as ViewGroup
            (texts.getChildAt(0) as TextView).setTextColor(if (selected) Color.WHITE else TEXT)
            (texts.getChildAt(1) as? TextView)?.setTextColor(if (selected) 0xDDFFFFFF.toInt() else MUTED)
        }
        val row = rows.getOrNull(index) ?: return
        post { row.requestRectangleOnScreen(Rect(0, 0, row.width, row.height)) }
    }

    private fun toggle(i: Int) {
        val g = game ?: return
        val e = entries.getOrNull(i) ?: return
        if (CheatStore.setEnabled(context, g, i, !e.enabled)) changed(g)
    }

    private fun changed(g: String) {
        EmuNative.applyCheats(context, g)
        BottomScreenController.cheatsChanged()
        reload()
    }

    private fun openForm() {
        nameField.setText("")
        codeField.setText("")
        showHelp(invalid = false)
        form.visibility = VISIBLE
        codeField.requestFocus()
        post {
            context.getSystemService(InputMethodManager::class.java)
                ?.showSoftInput(codeField, InputMethodManager.SHOW_IMPLICIT)
        }
    }

    private fun closeForm() {
        context.getSystemService(InputMethodManager::class.java)?.hideSoftInputFromWindow(windowToken, 0)
        nameField.clearFocus()
        codeField.clearFocus()
        form.visibility = GONE
        refresh()
    }

    private fun showHelp(invalid: Boolean) {
        formHelp.text = if (invalid) {
            t("cheats_code_invalid", "DSnes does not recognize this code. Game Genie codes have a dash in the middle (DD62-3B1F).")
        } else {
            t("cheats_code_help", "Game Genie (DD62-3B1F), Pro Action Replay (7E0DBE05) or address=value (7E0DBE=05). Several codes: join them with +.")
        }
        formHelp.setTextColor(if (invalid) ERROR else MUTED)
        codeField.background = rounded(FIELD, 12f, if (invalid) ERROR else EDGE)
    }

    private fun save() {
        val g = game ?: return
        val code = CheatStore.normalize(codeField.text.toString())
        if (code == null) {
            showHelp(invalid = true)
            return
        }
        val name = nameField.text.toString().trim().ifEmpty {
            t("cheats_default_name", "Code @n").replace("@n", "${entries.size + 1}")
        }
        if (!CheatStore.add(context, g, name, code)) return
        index = entries.size + 1
        closeForm()
        changed(g)
    }
}
