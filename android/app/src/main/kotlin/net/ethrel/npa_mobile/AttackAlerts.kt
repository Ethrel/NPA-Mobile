package net.ethrel.npa_mobile

import android.Manifest
import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.job.JobInfo
import android.app.job.JobParameters
import android.app.job.JobScheduler
import android.app.job.JobService
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.text.format.DateFormat
import android.util.Log
import androidx.core.app.NotificationChannelCompat
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import org.json.JSONException
import org.json.JSONObject
import org.json.JSONTokener
import java.io.IOException
import java.net.HttpURLConnection
import java.net.URL
import java.util.Date
import kotlin.concurrent.thread

/** The game refused the key, such as after the player made a new one. */
class BadKeyException(message: String) : IOException(message)

/** Checks games for attacks and other news, and notifies the player. Call it off the main thread. */
class AttackAlerts(private val context: Context) {
    private val store = AlertStore(context)

    /** Turns alerts on. Attacks already under way aren't announced: the player is looking at the game. */
    fun turnOn(id: String, url: String, key: String): WatchedGame {
        val scan = fetch(url, id, key)
        val game = checked(WatchedGame(id, url, key, scan.name), scan)
        store.update(id) { game }
        schedule()
        return game
    }

    /** Changes which [alerts] the game has. The new ones start from now. */
    fun choose(id: String, alerts: Set<Alert>) {
        // First and by itself, because turning one off has to work without a connection.
        store.update(id) { it?.keeping(alerts) }
        if (store.games().any { it.id == id && it.alerts != alerts }) add(id, alerts)
    }

    private fun add(id: String, alerts: Set<Alert>) = synchronized(checking) {
        val game = store.games().firstOrNull { it.id == id } ?: return@synchronized
        val scan = fetch(game.url, id, game.key)
        announce(game, scan)
        store.update(id) { if (it?.key == game.key) checked(it.copy(alerts = alerts), scan) else it }
        schedule()
    }

    /** Turns alerts off and removes everything kept for the game, including alerts still showing. */
    fun turnOff(id: String) {
        store.update(id) { null }
        context.getSystemService(NotificationManager::class.java).run {
            for (shown in activeNotifications) if (shown.tag?.startsWith("$id@") == true || shown.tag == keyTag(id)) cancel(shown.tag, shown.id)
        }
        schedule()
    }

    /** Uses a new [key], if alerts are on for the game. */
    fun changeKey(id: String, key: String) {
        if (store.games().none { it.id == id && it.key != key }) return
        store.update(id) { it?.copy(key = key, nextCheck = 0) }
        checkDue()
    }

    fun isAnyDue() = store.games().any(::isDue)

    /** Alarms can be a little early. */
    private fun isDue(game: WatchedGame) = game.nextCheck != null && game.nextCheck <= System.currentTimeMillis() + 1000

    /** Checks the games that are due, then sets the alarm for the next one. */
    fun checkDue() {
        try {
            // The app and the job can both get here. The second finds nothing due.
            synchronized(checking) { store.games().filter(::isDue).forEach(::check) }
        } finally {
            schedule()
        }
    }

    private fun check(game: WatchedGame) {
        val change: (WatchedGame) -> WatchedGame? = try {
            val scan = fetch(game.url, game.id, game.key)
            NotificationManagerCompat.from(context).cancel(keyTag(game.id), 0)
            announce(game, scan)
            ({ if (scan.isOver) null else checked(it, scan) })
        } catch (error: BadKeyException) {
            Log.w(TAG, "Key refused for game ${game.id}: ${error.message}")
            warnAboutKey(game)
            ({ it.copy(nextCheck = null) })
        } catch (error: Exception) {
            // Offline, or the game is down or changed. Not worth a notification.
            if (error !is IOException && error !is JSONException) throw error
            Log.w(TAG, "Couldn't check game ${game.id}", error)
            ({ it.copy(nextCheck = System.currentTimeMillis() + RETRY) })
        }
        // The player may have turned it off or changed the key in the meantime.
        store.update(game.id) { if (it?.key == game.key) change(it) else it }
    }

    /** What to remember after [scan], for the alerts the game has. */
    private fun checked(game: WatchedGame, scan: Scan): WatchedGame {
        val now = System.currentTimeMillis()
        fun has(alert: Alert) = alert in game.alerts
        return game.copy(
            name = scan.name.ifEmpty { game.name },
            known = if (has(Alert.ATTACKS)) remember(game.known, scan, scan.attacks()) else emptyMap(),
            production = if (has(Alert.PRODUCTION)) scan.nextProduction else null,
            warnedFor = if (!has(Alert.PRODUCTION_SOON)) null else if (scan.isProductionSoon) scan.nextProduction else game.warnedFor,
            levels = if (has(Alert.RESEARCH)) scan.levels else emptyMap(),
            nextCheck = delayAfter(scan, game.alerts)?.let { now + it },
            lastCheck = now,
        )
    }

    private fun fetch(gameUrl: String, id: String, key: String): Scan {
        val url = Uri.parse(gameUrl).buildUpon().path("/api").clearQuery().fragment(null)
            .appendQueryParameter("game_number", id)
            .appendQueryParameter("code", key)
            .appendQueryParameter("api_version", "0.1")
            .build()
        val connection = URL(url.toString()).openConnection() as HttpURLConnection
        connection.connectTimeout = TIMEOUT
        connection.readTimeout = TIMEOUT
        connection.instanceFollowRedirects = false
        try {
            if (connection.responseCode != 200) throw IOException("HTTP ${connection.responseCode}")
            val body = connection.inputStream.bufferedReader().use { it.readText() }
            // An error is a list: ["api:error", "code_not_found_in_game"].
            val json = JSONTokener(body).nextValue() as? JSONObject
            if (json == null) {
                if ("not_found" in body) throw BadKeyException(body.take(100))
                throw IOException(body.take(100))
            }
            return Scan(json.getJSONObject("scanning_data"))
        } finally {
            connection.disconnect()
        }
    }

    /** Sets one alarm, for the earliest check but at least [wait] milliseconds away. */
    fun schedule(wait: Long = 5_000) {
        val alarms = context.getSystemService(AlarmManager::class.java)
        val intent = PendingIntent.getBroadcast(
            context, 0, Intent(context, AlertReceiver::class.java), PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )
        val next = store.games().mapNotNull { it.nextCheck }.minOrNull()
        AlertJob.keepRepeating(context, next != null)
        if (next == null) return alarms.cancel(intent)
        // Android may delay an alarm by most of the time until it, so a long wait
        // is made of short ones. It allows about 7 an hour while the phone sleeps.
        val now = System.currentTimeMillis()
        alarms.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, next.coerceIn(now + wait, now + MAX_WAIT), intent)
    }

    /** Tells the player what's new since [game] was last checked. */
    private fun announce(game: WatchedGame, scan: Scan) {
        if (Alert.ATTACKS in game.alerts) announceAttacks(game, scan, scan.attacks().filter { it.id !in game.known })
        if (Alert.RESEARCH in game.alerts) announceResearch(game, scan, newLevels(game.levels, scan))
        announceProduction(game, scan)
    }

    private fun announceProduction(game: WatchedGame, scan: Scan) {
        val credits = scan.cash?.let { "You have $$it to spend" }
        // They share a tag, so the news replaces the warning.
        val tag = "${game.id}@production"
        if (game.production != null && scan.tick >= game.production) {
            notify(tag, game, "Production is in", listOf(credits?.plus(".") ?: "Your new credits are ready."), "Production is in", Channel.PRODUCTION)
        }
        if (Alert.PRODUCTION_SOON in game.alerts && scan.isProductionSoon && game.warnedFor != scan.nextProduction) {
            val title = "Production at ${clock(scan.millisUntilProduction!!)}"
            notify(tag, game, title, listOf(credits?.plus(" before then.") ?: "Spend your credits before then."), "Production soon", Channel.PRODUCTION)
        }
    }

    private fun announceResearch(game: WatchedGame, scan: Scan, levels: List<Pair<String, Int>>) {
        if (levels.isEmpty()) return
        val title = levels.joinToString { (name, level) -> "$name is now level $level" }
        val next = scan.researching?.let { "Now researching $it." } ?: "Choose what to research next."
        notify("${game.id}@research@${scan.tick}", game, title, listOf(next), "Research finished", Channel.RESEARCH)
    }

    private fun announceAttacks(game: WatchedGame, scan: Scan, attacks: List<Attack>) {
        if (attacks.isEmpty()) return
        val stars = attacks.map { it.starName }.distinct()
        val title = if (stars.size == 1) "Attack on ${stars[0]}" else "Attacks on ${stars.size} of your stars"
        val lines = attacks.map { attack ->
            val ships = attack.ships?.let { if (it == 1) ": 1 ship" else ": $it ships" }.orEmpty()
            val target = if (stars.size == 1) "" else " → ${attack.starName}"
            "${attack.attacker}$ships$target, ${arrival(scan, attack)}"
        }
        notify("${game.id}@${scan.tick}", game, title, lines, "New attack")
    }

    private fun arrival(scan: Scan, attack: Attack): String {
        val ticks = if (attack.ticks == 1) "1 tick" else "${attack.ticks} ticks"
        if (scan.isTurnBased || !scan.isRunning) return "lands in $ticks"
        return "lands ${clock(scan.millisUntil(attack.ticks), day = "EEE")} ($ticks)"
    }

    /** The time of day in [millis] milliseconds. */
    private fun clock(millis: Long, day: String = ""): CharSequence {
        val hours = if (DateFormat.is24HourFormat(context)) "Hmm" else "hmma"
        val format = DateFormat.getBestDateTimePattern(context.resources.configuration.locales[0], day + hours)
        return DateFormat.format(format, Date(System.currentTimeMillis() + millis))
    }

    private fun warnAboutKey(game: WatchedGame) = notify(
        keyTag(game.id), game, "Alerts have stopped",
        listOf("The API key for ${game.name} no longer works. Open the game and make a new one."),
        "Alerts have stopped",
    )

    private fun keyTag(id: String) = "$id!key"

    /** [publicTitle] is what a locked phone shows, if it's set to hide sensitive content. */
    private fun notify(tag: String, game: WatchedGame, title: String, lines: List<String>, publicTitle: String, channel: Channel = Channel.ATTACKS) {
        if (!canNotify(context)) return
        val manager = NotificationManagerCompat.from(context)
        manager.createNotificationChannel(
            NotificationChannelCompat.Builder(channel.id, channel.importance).setName(channel.title).setVibrationEnabled(true).build(),
        )
        val open = Intent(context, MainActivity::class.java).putExtra(EXTRA_GAME, game.url)
        fun builder(title: String) = NotificationCompat.Builder(context, channel.id)
            .setSmallIcon(R.drawable.ic_attack)
            .setColor(0xFF5C61BA.toInt())
            .setContentTitle(title)
            .setSubText(game.name)
            .setCategory(NotificationCompat.CATEGORY_EVENT)
            .setPriority(NotificationCompat.PRIORITY_HIGH)
            // Android 7 has no channels, and is silent without this.
            .setDefaults(NotificationCompat.DEFAULT_SOUND)
        manager.notify(
            tag, 0,
            builder(title)
                .setContentText(lines.joinToString("; "))
                .setStyle(NotificationCompat.BigTextStyle().bigText(lines.joinToString("\n")))
                .setContentIntent(PendingIntent.getActivity(context, game.id.hashCode(), open, PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT))
                .setAutoCancel(true)
                .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
                .setPublicVersion(builder(publicTitle).build())
                .build(),
        )
    }

    /** Android lists these in the app's notification settings, so each can be silenced there. */
    private enum class Channel(val id: String, val title: String, val importance: Int) {
        ATTACKS("attacks", "Attacks", NotificationManagerCompat.IMPORTANCE_HIGH),
        PRODUCTION("production", "Production", NotificationManagerCompat.IMPORTANCE_DEFAULT),
        RESEARCH("research", "Research", NotificationManagerCompat.IMPORTANCE_DEFAULT),
    }

    companion object {
        const val EXTRA_GAME = "game"
        private const val TAG = "AttackAlerts"
        private val checking = Any()
        private const val TIMEOUT = 15_000
        private const val RETRY = 10 * 60_000L
        const val MAX_WAIT = 15 * 60_000L

        fun canNotify(context: Context): Boolean {
            return !needsPermission(context) && NotificationManagerCompat.from(context).areNotificationsEnabled()
        }

        /** Whether Android will still show its own question about notifications. */
        fun needsPermission(context: Context) = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            context.checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED
    }
}

/** Runs when the alarm goes off, and after a restart or an update, which clear alarms. */
class AlertReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val alerts = AttackAlerts(context.applicationContext)
        // Before anything else, because Android may close the app at any moment,
        // such as after a backup, and without an alarm the checks would stop.
        alerts.schedule(wait = AttackAlerts.MAX_WAIT)
        val result = goAsync()
        thread {
            try {
                // The job sets its own alarm when it's done.
                if (alerts.isAnyDue()) AlertJob.start(context) else alerts.schedule()
            } catch (error: Exception) {
                Log.e("AttackAlerts", "Alarm failed", error)
            } finally {
                result.finish()
            }
        }
    }
}

/**
 * Checks the games that are due. A job, because an alarm can wake a sleeping
 * phone but can't use the network. Waits for a connection if there is none.
 */
class AlertJob : JobService() {
    override fun onStartJob(params: JobParameters): Boolean {
        thread {
            try {
                AttackAlerts(applicationContext).checkDue()
            } catch (error: Exception) {
                Log.e("AttackAlerts", "Check failed", error)
            } finally {
                jobFinished(params, false)
            }
        }
        return true
    }

    /** Android ran out of time for it, or the connection dropped. True to try again. */
    override fun onStopJob(params: JobParameters) = true

    companion object {
        private const val ONCE = 1
        private const val REPEATING = 2

        private fun builder(context: Context, id: Int) = JobInfo.Builder(id, ComponentName(context, AlertJob::class.java))
            .setRequiredNetworkType(JobInfo.NETWORK_TYPE_ANY)

        /**
         * A backup for the alarm, which is lost if Android closes the app before it
         * sets the next one. Android repeats this by itself, but not on time.
         */
        fun keepRepeating(context: Context, on: Boolean) {
            val jobs = context.getSystemService(JobScheduler::class.java)
            if (!on) return jobs.cancel(REPEATING)
            // Setting it again would restart its wait, or stop it if it's running.
            if (jobs.getPendingJob(REPEATING) != null) return
            jobs.schedule(builder(context, REPEATING).setPeriodic(30 * 60_000L).setPersisted(true).build())
        }

        fun start(context: Context) {
            val jobs = context.getSystemService(JobScheduler::class.java)
            fun job() = builder(context, ONCE)
            // Only an expedited job can run while the phone sleeps. Android limits
            // them, so fall back to one that may have to wait.
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S &&
                jobs.schedule(job().setExpedited(true).build()) == JobScheduler.RESULT_SUCCESS
            ) return
            jobs.schedule(job().build())
        }
    }
}
