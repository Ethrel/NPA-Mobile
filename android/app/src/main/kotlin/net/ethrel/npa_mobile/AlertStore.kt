package net.ethrel.npa_mobile

import android.content.Context
import android.util.AtomicFile
import org.json.JSONObject
import java.io.File
import java.io.FileNotFoundException

/** A game with attack alerts turned on. */
data class WatchedGame(
    val id: String,
    /** The game's page, to open from an alert. */
    val url: String,
    /** The player's API key. Only ever sent to the game itself. */
    val key: String,
    val name: String,
    val known: KnownAttacks = emptyMap(),
    /** When to check next, or null if the key stopped working. */
    val nextCheck: Long? = 0,
    val lastCheck: Long? = null,
) {
    fun toJson(): JSONObject = JSONObject()
        .put("url", url).put("key", key).put("name", name)
        .put("known", JSONObject(known)).put("nextCheck", nextCheck).put("lastCheck", lastCheck)

    companion object {
        fun fromJson(id: String, json: JSONObject): WatchedGame {
            val known = json.getJSONObject("known")
            fun time(name: String) = if (json.has(name)) json.getLong(name) else null
            return WatchedGame(
                id, json.getString("url"), json.getString("key"), json.getString("name"),
                known.keys().asSequence().associateWith(known::getInt), time("nextCheck"), time("lastCheck"),
            )
        }
    }
}

/**
 * The games with alerts on. While there are none, nothing is saved at all.
 * Kept out of Android's cloud backups, because of the keys.
 */
class AlertStore(context: Context) {
    private val file = AtomicFile(File(context.noBackupFilesDir, "alerts.json"))

    fun games(): List<WatchedGame> = synchronized(lock) {
        val json = try {
            JSONObject(String(file.readFully()))
        } catch (_: FileNotFoundException) {
            return emptyList()
        }
        json.keys().asSequence().map { WatchedGame.fromJson(it, json.getJSONObject(it)) }.toList()
    }

    /** Replaces the game [id] with the result of [change], or removes it if that's null. */
    fun update(id: String, change: (WatchedGame?) -> WatchedGame?): Unit = synchronized(lock) {
        val games = games().associateBy { it.id }.toMutableMap()
        val changed = change(games[id])
        if (changed == null) games.remove(id) else games[id] = changed
        // Players who don't use alerts have no personal data saved for them.
        if (games.isEmpty()) return file.delete()
        val json = JSONObject()
        for (game in games.values) json.put(game.id, game.toJson())
        val stream = file.startWrite()
        stream.write(json.toString().toByteArray())
        file.finishWrite(stream)
    }

    private companion object {
        /** Shared, because a check and the app can use the file at once. */
        val lock = Any()
    }
}
