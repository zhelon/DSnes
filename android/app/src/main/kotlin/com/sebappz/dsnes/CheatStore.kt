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
