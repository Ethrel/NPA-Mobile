package net.ethrel.npa_mobile

import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test

class WatchedGameTest {
    private val game = WatchedGame(
        "9", "https://np.ironhelmet.com/game/9", "key", "Mu Test", mapOf("7>1" to 110), nextCheck = 5, lastCheck = 4,
        alerts = Alert.entries.toSet(), production = 120, warnedFor = 100, levels = mapOf("5" to 3), messagesSeen = "2026-12-27",
    )

    @Test
    fun `forgets what an alert saved when it's turned off`() {
        assertEquals(game, game.keeping(game.alerts))
        fun without(alert: Alert) = game.keeping(game.alerts - alert)
        assertTrue(without(Alert.ATTACKS).known.isEmpty())
        assertEquals(null, without(Alert.PRODUCTION_SOON).warnedFor)
        assertEquals(null, without(Alert.PRODUCTION).production)
        assertTrue(without(Alert.RESEARCH).levels.isEmpty())
        assertEquals(null, without(Alert.MESSAGES).messagesSeen)
        assertEquals(5L, without(Alert.RESEARCH).nextCheck)
    }

    @Test
    fun `doesn't add alerts, which need a check first`() {
        val attacks = game.keeping(setOf(Alert.ATTACKS))
        assertFalse(Alert.RESEARCH in attacks.keeping(Alert.entries.toSet()).alerts)
    }

    @Test
    fun `is the same after saving`() {
        assertEquals(game, WatchedGame.fromJson("9", game.toJson()))
    }
}
