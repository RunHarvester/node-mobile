package com.runharvester.node

import android.Manifest
import android.app.NotificationManager
import android.content.Intent
import android.content.pm.PackageManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/** The bridge the Dart side uses for everything that needs Android APIs (no plugin packages). */
class MainActivity : FlutterActivity() {
    private var pendingNotificationResult: MethodChannel.Result? = null
    private val updater by lazy { AppUpdater(this) }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "dataDir" -> result.success(NodeBridge.dataDir(this))
                // The service owns the run loop, so the node always has its foreground notification.
                "start" -> {
                    NodeService.start(this)
                    result.success(null)
                }
                "retry" -> {
                    NodeService.retry(this)
                    result.success(null)
                }
                "stop" -> {
                    NodeService.stop(this)
                    result.success(null)
                }
                "running" -> result.success(Prefs.enabled(this))
                "startedAt" -> result.success(Prefs.startedAt(this))
                "notificationsAllowed" -> result.success(notificationsAllowed())
                "requestNotifications" -> requestNotifications(result)
                "openNotificationSettings" -> {
                    startActivity(
                        Intent(Settings.ACTION_APP_NOTIFICATION_SETTINGS).putExtra(Settings.EXTRA_APP_PACKAGE, packageName),
                    )
                    result.success(null)
                }
                "modeSeen" -> result.success(Prefs.modeSeen(this))
                "setModeSeen" -> {
                    Prefs.setModeSeen(this)
                    result.success(null)
                }
                "version" -> result.success(packageManager.getPackageInfo(packageName, 0).versionName)
                "batteryExempt" -> result.success(batteryExempt())
                "requestBatteryExemption" -> requestBatteryExemption(call.argument<Boolean>("force") == true, result)
                "checkUpdate" -> updater.check(result)
                "downloadUpdate" -> updater.download(result)
                "installUpdate" -> updater.install(result)
                else -> result.notImplemented()
            }
        }
    }

    private fun notificationsAllowed() = getSystemService(NotificationManager::class.java).areNotificationsEnabled()

    /** Asks once; later calls only report the current state. */
    private fun requestNotifications(result: MethodChannel.Result) {
        val needed = Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
            checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) != PackageManager.PERMISSION_GRANTED

        if (!needed || Prefs.notificationsAsked(this) || pendingNotificationResult != null) {
            result.success(notificationsAllowed())
            return
        }

        Prefs.setNotificationsAsked(this)
        pendingNotificationResult = result
        requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), NOTIFICATION_REQUEST)
    }

    override fun onRequestPermissionsResult(requestCode: Int, permissions: Array<out String>, grantResults: IntArray) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)

        if (requestCode == NOTIFICATION_REQUEST) {
            pendingNotificationResult?.success(notificationsAllowed())
            pendingNotificationResult = null
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        updater.onActivityResult(requestCode, resultCode)
    }

    private fun batteryExempt() = getSystemService(PowerManager::class.java).isIgnoringBatteryOptimizations(packageName)

    /** Shows the system dialog once; `force` is the Settings item that asks again. */
    private fun requestBatteryExemption(force: Boolean, result: MethodChannel.Result) {
        if (batteryExempt() || (!force && Prefs.batteryAsked(this))) {
            result.success(batteryExempt())
            return
        }

        Prefs.setBatteryAsked(this)
        startActivity(
            Intent(Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS, Uri.parse("package:$packageName")),
        )
        result.success(false)
    }

    private companion object {
        const val CHANNEL = "com.runharvester.node/native"
        const val NOTIFICATION_REQUEST = 1
    }
}
