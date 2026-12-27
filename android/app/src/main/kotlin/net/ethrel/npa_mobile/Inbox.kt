package net.ethrel.npa_mobile

import android.webkit.CookieManager
import org.json.JSONArray
import org.json.JSONException
import org.json.JSONObject
import org.json.JSONTokener
import java.io.IOException

/** The game doesn't know who's asking: the player signed out, or their sign-in ended. */
class SignedOutException : IOException("Not signed in")

/** A conversation in the game's inbox. */
data class Message(
    /** The number of the player who started it. */
    val from: Int,
    val subject: String,
    val replies: Int,
    val isUnread: Boolean,
    /** When it was started or last replied to. The game's dates sort as text. */
    val time: String,
)

/**
 * Reads the game's answer, such as ["message:new_messages", {"messages": [...]}].
 * Errors get logged, so they never include any of it: it has the player's messages.
 */
fun readMessages(answer: String): List<Message> = try {
    readReport((JSONTokener(answer).nextValue() as? JSONArray)?.opt(1))
} catch (_: JSONException) {
    throw IOException("Unexpected answer about messages")
}

private fun readReport(report: Any?): List<Message> {
    if (report == "login_required") throw SignedOutException()
    val messages = (report as? JSONObject)?.getJSONArray("messages") ?: throw IOException("No messages in the answer")
    return List(messages.length()) {
        val message = messages.getJSONObject(it)
        val payload = message.getJSONObject("payload")
        Message(
            from = payload.optInt("from_uid", -1),
            subject = payload.optString("subject"),
            replies = message.optInt("comment_count"),
            isUnread = message.optString("status") == "unread",
            time = message.optString("activity").ifEmpty { message.getString("created") },
        )
    }
}

/** Unread messages and replies since [seen], newest first. None if [seen] is null: that's the first look. */
fun newMessages(messages: List<Message>, seen: String?): List<Message> =
    if (seen == null) emptyList() else messages.filter { it.isUnread && it.time > seen }.sortedByDescending { it.time }

/**
 * The player's sign-in to the game, which the game's page keeps in the app's
 * browser. Only message alerts use it. It's read each time and never copied
 * anywhere, and the browser only gives a page's cookies for that page's site.
 */
object SignIn {
    fun cookieFor(url: String): String = browser { it.getCookie(url) } ?: throw SignedOutException()

    /**
     * Keeps [renewed] cookies, as the browser would, so the player stays signed in.
     * Not if they changed since [sent]: the player may have signed out meanwhile.
     */
    fun keep(url: String, sent: String, renewed: List<String>) {
        if (renewed.isEmpty()) return
        browser {
            if (it.getCookie(url) != sent) return@browser
            for (cookie in renewed) it.setCookie(url, cookie)
            it.flush()
        }
    }

    private fun <T> browser(use: (CookieManager) -> T): T = try {
        use(CookieManager.getInstance())
    } catch (error: RuntimeException) {
        // Android can't start the browser while it's being updated.
        throw IOException("The browser isn't available", error)
    }
}
