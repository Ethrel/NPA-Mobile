package net.ethrel.npa_mobile

import android.Manifest
import android.content.ActivityNotFoundException
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.os.PowerManager
import android.provider.Settings
import android.util.Log
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors
import kotlin.concurrent.thread

/** Shows the app, and lets it control the alerts. Keep in step with attack_alerts.dart. */
class MainActivity : FlutterActivity() {
    private val alerts by lazy { AttackAlerts(applicationContext) }
    private val background = Executors.newSingleThreadExecutor()
    private var channel: MethodChannel? = null
    private var permissionResult: MethodChannel.Result? = null

    /** The game of the alert that opened the app, until the app asks for it. */
    private var openedGame: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        // Not when Android restores the app: that repeats the old intent.
        if (savedInstanceState == null) openedGame = intent.getStringExtra(AttackAlerts.EXTRA_GAME)
        super.onCreate(savedInstanceState)
        // Catches up if Android held a check back, and restarts the alarm if it
        // was dropped, such as after a force stop. Not on [background], where a
        // slow connection would hold up the player's own changes.
        thread {
            try {
                alerts.checkDue()
            } catch (error: Exception) {
                Log.e("AttackAlerts", "Check failed", error)
            }
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra(AttackAlerts.EXTRA_GAME)?.let { channel?.invokeMethod("open", it) }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        channel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "npa_mobile/alerts").apply {
            setMethodCallHandler(::onCall)
        }
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "npa_mobile/links").setMethodCallHandler { call, result ->
            try {
                startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(call.arguments as String)))
                result.success(null)
            } catch (error: ActivityNotFoundException) {
                result.error("browser", error.message, null)
            }
        }
    }

    override fun onDestroy() {
        background.shutdown()
        super.onDestroy()
    }

    private fun onCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "openedGame" -> result.success(openedGame.also { openedGame = null })
            "requestPermission" -> requestPermission(result)
            "openSettings" -> {
                startActivity(
                    Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
                )
                result.success(null)
            }
            "isUnrestricted" ->
                result.success(getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName))
            "openBatterySettings" -> {
                openBatterySettings()
                result.success(null)
            }
            "games" -> answer(result) { AlertStore(applicationContext).games().map(::describe) }
            "turnOn" -> answer(result) {
                describe(alerts.turnOn(call.argument("id")!!, call.argument("url")!!, call.argument("key")!!))
            }
            "choose" -> answer(result) {
                val chosen = call.argument<List<String>>("alerts")!!
                alerts.choose(call.argument("id")!!, Alert.entries.filter { it.id in chosen }.toSet())
            }
            "turnOff" -> answer(result) { alerts.turnOff(call.argument("id")!!) }
            "changeKey" -> answer(result) { alerts.changeKey(call.argument("id")!!, call.argument("key")!!) }
            else -> result.notImplemented()
        }
    }

    /** Opens the app's own battery page, or its info page on phones that don't offer that. */
    private fun openBatterySettings() {
        val app = Uri.fromParts("package", packageName, null)
        try {
            // Android has no public name for this page.
            startActivity(Intent("android.settings.VIEW_ADVANCED_POWER_USAGE_DETAIL", app))
        } catch (error: RuntimeException) {
            // It's missing, or this phone doesn't let apps open it.
            Log.i("AttackAlerts", "No battery page", error)
            startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS, app))
        }
    }

    private fun describe(game: WatchedGame) = mapOf(
        "id" to game.id, "url" to game.url, "name" to game.name, "lastCheck" to game.lastCheck, "stopped" to (game.nextCheck == null),
        "alerts" to game.alerts.map { it.id },
    )

    /** Runs [work] off the main thread, because it uses files or the network. */
    private fun answer(result: MethodChannel.Result, work: () -> Any?) = background.execute {
        try {
            val value = work().takeIf { it != Unit }
            runOnUiThread { result.success(value) }
        } catch (error: Exception) {
            Log.w("AttackAlerts", "Request failed", error)
            val code = when (error) {
                is BadKeyException -> "key"
                is SignedOutException -> "signedOut"
                else -> "failed"
            }
            runOnUiThread { result.error(code, error.message, null) }
        }
    }

    private fun requestPermission(result: MethodChannel.Result) {
        if (!AttackAlerts.needsPermission(this) || permissionResult != null) {
            return result.success(AttackAlerts.canNotify(this))
        }
        permissionResult = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), PERMISSION_REQUEST)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode != PERMISSION_REQUEST) return
        permissionResult?.success(AttackAlerts.canNotify(this))
        permissionResult = null
    }

    private companion object {
        const val PERMISSION_REQUEST = 1
    }
}
