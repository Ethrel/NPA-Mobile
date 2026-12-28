package net.ethrel.npa_mobile

import org.json.JSONObject
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

private const val ME = 5
private const val ENEMY = 8
private const val FRIEND = 9

class ScanTest {
    /** Star 1 is the player's, at 0,0. Star 2 is the enemy's, at 1,0. */
    private fun scan(vararg carriers: Pair<Int, String>, extra: String = "", war: Int = 0, friendAi: Int = 0) = Scan(
        JSONObject(
            """{
            "playerUid": $ME, "name": "Mu Test", "tick": 100, "tickRate": 60, "tickFragment": 0.5,
            "started": true, "paused": false, "gameOver": false, "turnBased": 0, "fleetSpeed": 0.05,
            "config": {"alliances": 1},
            "stars": {
                "1": {"uid": 1, "n": "Home", "puid": $ME, "x": 0, "y": 0},
                "2": {"uid": 2, "n": "Away", "puid": $ENEMY, "x": 1, "y": 0}
            },
            "players": {
                "$ME": {"alias": "Me", "ai": 0, "war": {"$ENEMY": 3, "$FRIEND": $war}},
                "$ENEMY": {"alias": "Gorn", "ai": 0},
                "$FRIEND": {"alias": "Pal", "ai": $friendAi}
            },
            "fleets": {${carriers.joinToString { (id, json) -> "\"$id\": $json" }}}
            }""",
        ).apply { JSONObject("{$extra}").let { more -> more.keys().forEach { put(it, more.get(it)) } } },
    )

    private fun carrier(owner: Int, star: Int?, x: Double = 0.5, delay: Int = 0, speed: Double = 0.05) =
        """{"puid": $owner, "x": $x, "y": 0, "st": 40, "speed": $speed, "o": ${if (star == null) "[]" else "[[$delay, $star, 0, 0]]"}}"""

    @Test
    fun `finds an enemy carrier heading for the player's star`() {
        val attack = scan(7 to carrier(ENEMY, 1)).attacks().single()
        assertEquals(Attack("7", "1", "Home", "Gorn", 40, 10), attack)
    }

    @Test
    fun `ignores carriers that aren't attacking`() {
        val scan = scan(1 to carrier(ME, 1), 2 to carrier(ENEMY, 2), 3 to carrier(ENEMY, null), 4 to carrier(ENEMY, 99))
        assertTrue(scan.attacks().isEmpty())
    }

    @Test
    fun `ignores formal allies, but not lapsed ones or computer players`() {
        val carrier = 7 to carrier(FRIEND, 1)
        assertTrue(scan(carrier).attacks().isEmpty())
        assertEquals(1, scan(carrier, war = 3).attacks().size)
        assertEquals(1, scan(carrier, war = 1).attacks().size)
        assertEquals(1, scan(carrier, friendAi = 1).attacks().size)
        assertEquals(1, scan(carrier, extra = """"config": {"alliances": 0}""").attacks().size)
    }

    @Test
    fun `counts the ticks until arrival`() {
        fun ticks(json: String) = scan(7 to json).attacks().single().ticks
        assertEquals(10, ticks(carrier(ENEMY, 1)))
        assertEquals(11, ticks(carrier(ENEMY, 1, x = 0.51)))
        assertEquals(4, ticks(carrier(ENEMY, 1, speed = 0.15)))
        assertEquals(13, ticks(carrier(ENEMY, 1, delay = 3)))
        assertEquals(1, ticks(carrier(ENEMY, 1, x = 0.0)))
    }

    @Test
    fun `puts the soonest attack first`() {
        val scan = scan(1 to carrier(ENEMY, 1, x = 0.9), 2 to carrier(ENEMY, 1, x = 0.1))
        assertEquals(listOf("2", "1"), scan.attacks().map { it.carrier })
    }

    @Test
    fun `reads the older game's names`() {
        val old = JSONObject(
            """{"player_uid": 0, "name": "Old", "tick": 3, "tick_rate": 60, "tick_fragment": 0, "started": true,
            "paused": false, "game_over": 0, "turn_based": 1, "fleet_speed": 0.05,
            "stars": {"1": {"n": "Home", "puid": 0, "x": "0", "y": "0"}}, "players": {"1": {"alias": "Gorn"}},
            "fleets": {"7": {"puid": 1, "x": "0.3", "y": "0", "st": 2, "w": 1, "o": [[0, 1, 0, 0]]}}}""",
        )
        val scan = Scan(old)
        assertEquals(2, scan.attacks().single().ticks)
        assertTrue(scan.isTurnBased)
    }

    @Test
    fun `remembers a carrier that leaves scanning range until it was due`() {
        val seen = scan(7 to carrier(ENEMY, 1))
        val known = remember(emptyMap(), seen, seen.attacks())
        assertEquals(mapOf("7>1" to 110), known)
        val hidden = scan(extra = """"tick": 109""")
        assertEquals(known, remember(known, hidden, hidden.attacks()))
        val late = scan(extra = """"tick": 110""")
        assertTrue(remember(known, late, late.attacks()).isEmpty())
    }

    @Test
    fun `forgets a carrier that turns away`() {
        val seen = scan(7 to carrier(ENEMY, 1))
        val turned = scan(7 to carrier(ENEMY, 2))
        assertTrue(remember(remember(emptyMap(), seen, seen.attacks()), turned, turned.attacks()).isEmpty())
    }

    /** Production every 20 ticks, the next one [left] ticks away, halfway through a tick. */
    private fun production(left: Int, extra: String = "") =
        scan(extra = """"productionRate": 20, "productionCounter": ${20 - left}$extra""")

    @Test
    fun `knows when production is`() {
        assertEquals(102, production(2).nextProduction)
        assertEquals(120, production(20).nextProduction)
        assertEquals(90 * 60_000L, production(2).millisUntilProduction)
        assertNull(scan().nextProduction)
        assertNull(production(2, """, "paused": true""").millisUntilProduction)
        assertNull(production(2, """, "turnBased": 1""").millisUntilProduction)
    }

    @Test
    fun `warns within an hour of production`() {
        assertTrue(production(1).isProductionSoon)
        assertFalse(production(2).isProductionSoon)
        assertTrue(production(5, """, "tickRate": 10""").isProductionSoon)
        assertFalse(production(1, """, "tickFragment": 1""").isProductionSoon)
        assertFalse(production(1, """, "gameOver": true""").isProductionSoon)
    }

    @Test
    fun `checks an hour before production if the ticks are too long`() {
        val minute = 60_000L
        val soon = setOf(Alert.PRODUCTION_SOON)
        val long = production(1, """, "tickRate": 240""")
        assertEquals(60 * minute, delayAfter(long, soon))
        assertEquals(121 * minute + 30_000, delayAfter(long))
        assertEquals(30 * minute, delayAfter(production(2), soon))
        assertEquals(30 * minute + 90_000, delayAfter(production(3), soon))
    }

    @Test
    fun `finds technologies that went up`() {
        fun levels(weapons: Int) = scan(
            extra = """"players": {"$ME": {"cash": 113, "researching": 5, "tech": {"0": {"level": 2}, "5": {"level": $weapons}}}}""",
        )
        val before = levels(3)
        assertEquals(mapOf("0" to 2, "5" to 3), before.levels)
        assertEquals("Weapons", before.researching)
        assertEquals(113, before.cash)
        assertEquals(listOf("Weapons" to 4), newLevels(before.levels, levels(4)))
        assertTrue(newLevels(before.levels, before).isEmpty())
        assertTrue(newLevels(emptyMap(), levels(4)).isEmpty())
    }

    @Test
    fun `checks just after the next tick`() {
        val minute = 60_000L
        assertEquals(30 * minute + 90_000, delayAfter(scan()))
        assertEquals(5 * minute, delayAfter(scan(extra = """"tickFragment": 1.2""")))
        assertEquals(60 * minute, delayAfter(scan(extra = """"paused": true""")))
        assertEquals(30 * minute, delayAfter(scan(extra = """"turnBased": 1""")))
        assertNull(delayAfter(scan(extra = """"gameOver": true""")))
    }
}
