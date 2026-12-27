package net.ethrel.npa_mobile

import org.json.JSONObject
import kotlin.math.ceil
import kotlin.math.hypot

/** An enemy carrier on its way to one of the player's stars. */
data class Attack(
    val carrier: String,
    val star: String,
    val starName: String,
    val attacker: String,
    /** Null if the scan doesn't show it. */
    val ships: Int?,
    /** Whole ticks until it lands. */
    val ticks: Int,
) {
    val id get() = "$carrier>$star"
}

/** What the game's API says one player can see. */
class Scan(private val data: JSONObject) {
    private val stars = data.getJSONObject("stars")
    private val carriers = data.getJSONObject("fleets")
    private val players = data.getJSONObject("players")
    private val me = either("playerUid", "player_uid").toInt()

    val name: String = data.optString("name")
    val tick = data.getInt("tick")
    val isOver = flag("gameOver", "game_over")
    val isRunning = flag("started") && !flag("paused")
    val isTurnBased = flag("turnBased", "turn_based")
    private val tickMillis = either("tickRate", "tick_rate") * 60_000

    /** The names differ between versions of the game, and so do 1 and true. */
    private fun either(vararg names: String): Double =
        names.firstOrNull(data::has)?.let { data.optDouble(it, 0.0) } ?: 0.0

    private fun flag(vararg names: String) =
        names.any { data.optBoolean(it) || data.optDouble(it, 0.0) != 0.0 }

    /** Milliseconds until [ticks] ticks from now. Zero or less if it's due. */
    fun millisUntil(ticks: Int): Long = ((ticks - either("tickFragment", "tick_fragment")) * tickMillis).toLong()

    fun shows(carrier: String) = carriers.has(carrier)

    /** Every enemy carrier whose next stop is the player's star, soonest first. */
    fun attacks(): List<Attack> = carriers.keys().asSequence().mapNotNull { attackBy(it) }.sortedBy { it.ticks }.toList()

    private fun attackBy(id: String): Attack? {
        val carrier = carriers.getJSONObject(id)
        val owner = carrier.optInt("puid", -1)
        // An order is [delay, star, action, ships].
        val order = carrier.optJSONArray("o")?.optJSONArray(0) ?: return null
        val starId = order.optInt(1).toString()
        val star = stars.optJSONObject(starId) ?: return null
        if (star.optInt("puid", -1) != me || owner == me || isAlly(owner)) return null

        val distance = hypot(star.getDouble("x") - carrier.getDouble("x"), star.getDouble("y") - carrier.getDouble("y"))
        val speed = carrier.optDouble("speed", 0.0).takeIf { it > 0 }
            ?: (either("fleetSpeed", "fleet_speed") * if (carrier.optInt("w") != 0) 3 else 1)
        val flight = if (speed > 0) ceil(distance / speed - 1e-6).toInt() else 0
        return Attack(
            carrier = id,
            star = starId,
            starName = star.optString("n"),
            attacker = players.optJSONObject(owner.toString())?.optString("alias").orEmpty().ifEmpty { "Unknown" },
            ships = if (carrier.has("st")) carrier.optInt("st") else null,
            ticks = order.optInt(0) + flight.coerceAtLeast(1),
        )
    }

    /** Whether [other] is a formal ally. The same rule as the Agent's: computer players are nobody's ally. */
    private fun isAlly(other: Int): Boolean {
        if ((data.optJSONObject("config")?.optInt("alliances") ?: 0) == 0) return false
        val mine = players.optJSONObject(me.toString()) ?: return false
        val theirs = players.optJSONObject(other.toString()) ?: return false
        if (mine.optInt("ai") != 0 || theirs.optInt("ai") != 0) return false
        return mine.optJSONObject("war")?.optInt(other.toString(), -1) == 0
    }
}

/** The attacks the player has been told about, as [Attack.id] to the tick each one lands on. */
typealias KnownAttacks = Map<String, Int>

/**
 * What to remember after [scan]. A carrier that flies out of scanning range is
 * remembered until it was due, so it isn't announced again if it comes back.
 */
fun remember(known: KnownAttacks, scan: Scan, attacks: List<Attack>): KnownAttacks =
    known.filter { (id, lands) -> !scan.shows(id.substringBefore('>')) && lands > scan.tick } +
        attacks.associate { it.id to scan.tick + it.ticks }

private const val MINUTE = 60_000L

/** How long to wait before the next check, or null if the game is over. */
fun delayAfter(scan: Scan): Long? = when {
    scan.isOver -> null
    !scan.isRunning -> 60 * MINUTE
    // A turn can end early, once everyone has submitted it.
    scan.isTurnBased -> 30 * MINUTE
    // Ticks can be a little late.
    else -> scan.millisUntil(1).let { if (it > 0) it + 3 * MINUTE / 2 else 5 * MINUTE }
}
