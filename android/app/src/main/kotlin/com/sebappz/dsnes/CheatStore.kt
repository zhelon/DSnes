package com.sebappz.dsnes

import android.content.Context
import org.json.JSONArray
import org.json.JSONObject
import java.io.File

/**
 * Cheat codes of each game for the built-in emulator, one JSON file per game
 * next to its battery save (`emu/saves/<rom name>.cheats.json`), so backups
 * carry them. The library (top engine) edits the list; the bottom screen
 * switches codes on or off and adds new ones while the game runs.
 *
 * File: `{"cheats":[{"name":"…","code":"…","enabled":true}]}`. Codes are
 * checked in Dart (lib/library/cheats.dart) before they are saved.
 */
object CheatStore {
    private const val SUFFIX = ".cheats.json"

    /** [game] is the ROM file name without extension, as the emulator's save. */
    private fun file(context: Context, game: String): File? {
        val safe = game.replace('/', '_').trim()
        if (safe.isEmpty() || safe == "." || safe == "..") return null
        return File(File(context.filesDir, "emu/saves"), safe + SUFFIX)
    }

    /** The game's list as JSON, or null when it has none. */
    @Synchronized
    fun read(context: Context, game: String): String? {
        val f = file(context, game) ?: return null
        return if (f.isFile) f.readText() else null
    }

    /** Saves [json] (a valid list) as the game's list; an empty list deletes the file. */
    @Synchronized
    fun write(context: Context, game: String, json: String): Boolean {
        val f = file(context, game) ?: return false
        val list = JSONObject(json).optJSONArray("cheats") ?: JSONArray()
        if (list.length() == 0) {
            f.delete()
            return true
        }
        f.parentFile?.mkdirs()
        val tmp = File(f.parentFile, f.name + ".tmp")
        tmp.writeText(json)
        return tmp.renameTo(f)
    }

    /** Switches one code on or off; false when [index] is not in the list. */
    @Synchronized
    fun setEnabled(context: Context, game: String, index: Int, enabled: Boolean): Boolean {
        val json = read(context, game) ?: return false
        val root = JSONObject(json)
        val list = root.optJSONArray("cheats") ?: return false
        if (index !in 0 until list.length()) return false
        list.getJSONObject(index).put("enabled", enabled)
        return write(context, game, root.toString())
    }

    /** Adds a code, switched on, at the end of the game's list. */
    @Synchronized
    fun add(context: Context, game: String, name: String, code: String): Boolean {
        val root = read(context, game)?.let {
            try {
                JSONObject(it)
            } catch (_: Exception) {
                null
            }
        } ?: JSONObject()
        val list = root.optJSONArray("cheats") ?: JSONArray().also { root.put("cheats", it) }
        list.put(JSONObject().put("name", name).put("code", code).put("enabled", true))
        return write(context, game, root.toString())
    }

    private val gameGenie = Regex("^[0-9A-F]{4}-[0-9A-F]{4}$")
    private val actionReplay = Regex("^[0-9A-F]{8}$")
    private val raw = Regex("^([0-9A-F]{6})[=:]([0-9A-F]{2})$")
    private val rawCompare = Regex("^[0-9A-F]{6}=[0-9A-F]{2}\\?[0-9A-F]{2}$")
    private val separators = Regex("[+\\s,;]+")

    /**
     * The code in upper case, several joined by "+", or null when a part is
     * not a code the core understands. Same rules as `CheatCode.normalize`
     * in lib/library/cheats.dart, for the pause menu's form.
     */
    fun normalize(input: String): String? {
        val parts = input.uppercase().split(separators).filter { it.isNotEmpty() }
        if (parts.isEmpty()) return null
        val out = mutableListOf<String>()
        for (p in parts) {
            if (gameGenie.matches(p) || actionReplay.matches(p) || rawCompare.matches(p)) {
                out += p
                continue
            }
            val m = raw.matchEntire(p) ?: return null
            out += "${m.groupValues[1]}=${m.groupValues[2]}"
        }
        return out.joinToString("+")
    }

    /** The game's cheats, in order, for the pause menu. */
    data class Entry(val name: String, val code: String, val enabled: Boolean)

    fun entries(json: String?): List<Entry> {
        if (json == null) return emptyList()
        val list = try {
            JSONObject(json).optJSONArray("cheats")
        } catch (_: Exception) {
            null
        } ?: return emptyList()
        val out = mutableListOf<Entry>()
        for (i in 0 until list.length()) {
            val c = list.optJSONObject(i) ?: continue
            out += Entry(c.optString("name"), c.optString("code"), c.optBoolean("enabled"))
        }
        return out
    }

    /** The codes switched on, for [EmuNative.nativeSetCheats]. */
    fun enabledCodes(json: String?): Array<String> {
        if (json == null) return emptyArray()
        val list = try {
            JSONObject(json).optJSONArray("cheats")
        } catch (_: Exception) {
            null
        } ?: return emptyArray()
        val out = mutableListOf<String>()
        for (i in 0 until list.length()) {
            val c = list.optJSONObject(i) ?: continue
            val code = c.optString("code")
            if (c.optBoolean("enabled") && code.isNotBlank()) out += code
        }
        return out.toTypedArray()
    }
}
