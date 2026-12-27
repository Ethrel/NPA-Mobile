package net.ethrel.npa_mobile

import org.json.JSONArray
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Test
import java.io.IOException

class InboxTest {
    private val inbox = readMessages(
        JSONArray(
            """["message:new_messages", {"group": "game_diplomacy", "messages": [
            {"key": "a", "status": "unread", "created": "2026-12-27T09:00:00.000Z", "activity": "2026-12-27T11:00:00.000Z",
             "comment_count": 2, "payload": {"from_uid": 5, "subject": "Peace?", "body": "Hi"}},
            {"key": "b", "status": "unread", "created": "2026-12-27T10:00:00.000Z", "comment_count": 0,
             "payload": {"from_uid": 8, "subject": "Trade", "body": "Hello"}},
            {"key": "c", "status": "read", "created": "2026-12-27T12:00:00.000Z", "payload": {"from_uid": 5, "subject": "Mine"}}
            ]}]""",
        ),
    )

    @Test
    fun `reads messages`() {
        assertEquals(Message(5, "Peace?", 2, true, "2026-12-27T11:00:00.000Z"), inbox[0])
        assertEquals("2026-12-27T10:00:00.000Z", inbox[1].time)
    }

    @Test
    fun `finds unread ones since the last look`() {
        fun since(seen: String?) = newMessages(inbox, seen).map { it.subject }
        assertEquals(listOf("Peace?", "Trade"), since("2026-12-27T09:30:00.000Z"))
        assertEquals(listOf("Peace?"), since("2026-12-27T10:00:00.000Z"))
        assertEquals(listOf("Peace?", "Trade"), since(""))
        assertTrue(since(null).isEmpty())
        assertTrue(since("2026-12-27T12:00:00.000Z").isEmpty())
    }

    @Test
    fun `tells being signed out from other trouble`() {
        assertThrows(SignedOutException::class.java) { readMessages(JSONArray("""["order:error", "login_required"]""")) }
        val other = assertThrows(IOException::class.java) { readMessages(JSONArray("""["order:error", "busy"]""")) }
        assertTrue(other !is SignedOutException)
    }
}
