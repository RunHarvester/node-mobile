package com.runharvester.node

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.service.quicksettings.TileService
import android.content.ComponentName

/**
 * Keeps the node alive in the foreground. It owns the Rust run loop: the Flutter UI starts and stops it
 * through here, never directly, so a running node always has its notification.
 */
class NodeService : Service() {
    private val handler = Handler(Looper.getMainLooper())
    private lateinit var power: PowerMonitor
    private var wakeLock: PowerManager.WakeLock? = null
    private var charging = true

    private val refresh = object : Runnable {
        override fun run() {
            // A loop that ended in a terminal state has nothing to keep alive: drop the notification and the wake lock.
            if (NodeBridge.hasEnded()) {
                stopNode()
                return
            }

            syncWakeLock()
            notificationManager().notify(NOTIFICATION_ID, buildNotification())
            handler.postDelayed(this, REFRESH_MS)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        power = PowerMonitor(this) {
            charging = it
            syncWakeLock()
        }
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // START_STICKY redelivers a null intent after the process was killed.
        val action = intent?.action ?: ACTION_START

        NodeBridge.ensureInit(this)

        when (action) {
            ACTION_STOP -> {
                stopNode()
                return START_NOT_STICKY
            }
            ACTION_PAUSE -> NodeBridge.pause(PAUSE_SECONDS)
            ACTION_RESUME -> NodeBridge.resume()
            // A restart of the loop inside the running service: a STOP/START pair would race on the saved switch.
            ACTION_RETRY -> {
                NodeBridge.stop()
                NodeBridge.start()
            }
            else -> if (!startNode()) return START_NOT_STICKY
        }

        return START_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(refresh)
        power.stop()
        releaseWakeLock()
        super.onDestroy()
    }

    /** False when there is nothing to run: the owner is signed out or turned the node off before the kill. */
    private fun startNode(): Boolean {
        // Android requires startForeground after startForegroundService, even when there turns out to be nothing to run.
        // The overload with a type exists since Android 10; on 8 and 9 calling it kills the app.
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            startForeground(NOTIFICATION_ID, buildNotification(), ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE)
        } else {
            startForeground(NOTIFICATION_ID, buildNotification())
        }

        if (!NodeBridge.isSignedIn() || !Prefs.enabled(this)) {
            stopForeground(STOP_FOREGROUND_REMOVE)
            stopSelf()
            return false
        }

        Prefs.setStartedAt(this, System.currentTimeMillis())
        // Power first: the gate must know about the battery before the node can carry traffic.
        power.start()
        NodeBridge.start()
        handler.removeCallbacks(refresh)
        handler.postDelayed(refresh, REFRESH_MS)
        TileService.requestListeningState(this, ComponentName(this, NodeTileService::class.java))

        return true
    }

    private fun stopNode() {
        Prefs.setEnabled(this, false)
        Prefs.setStartedAt(this, 0L)
        NodeBridge.stop()
        releaseWakeLock()
        stopForeground(STOP_FOREGROUND_REMOVE)
        stopSelf()
        TileService.requestListeningState(this, ComponentName(this, NodeTileService::class.java))
    }

    /** Held while the node can carry traffic; on battery with "only while charging" the phone is free to sleep. */
    private fun syncWakeLock() {
        if (!charging && NodeBridge.pausesOnBattery()) releaseWakeLock() else holdWakeLock()
    }

    /** Without it the CPU sleeps with the screen and the tunnel's keep-alives stop. */
    private fun holdWakeLock() {
        if (wakeLock?.isHeld == true) return

        wakeLock = getSystemService(PowerManager::class.java)
            .newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "runharvester:node")
            .apply {
                setReferenceCounted(false)
                acquire()
            }
    }

    private fun releaseWakeLock() {
        wakeLock?.takeIf { it.isHeld }?.release()
        wakeLock = null
    }

    private fun notificationManager() = getSystemService(NotificationManager::class.java)

    private fun buildNotification(): Notification {
        val manager = notificationManager()

        if (manager.getNotificationChannel(CHANNEL_ID) == null) {
            manager.createNotificationChannel(
                NotificationChannel(CHANNEL_ID, getString(R.string.notification_channel), NotificationManager.IMPORTANCE_LOW),
            )
        }

        val title = NodeBridge.stateTitle() ?: getString(R.string.notification_starting)
        val detail = NodeBridge.stateDetail()
        val speed = NodeBridge.currentSpeed()?.let { "↑ ${megabits(it[0])}  ↓ ${megabits(it[1])} Mbit/s" }
        val paused = detail == MANUAL_PAUSE
        val open = PendingIntent.getActivity(
            this,
            0,
            packageManager.getLaunchIntentForPackage(packageName),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
        )

        return Notification.Builder(this, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_node)
            .setContentTitle(title)
            .setContentText(detail ?: speed)
            .setContentIntent(open)
            .setOngoing(true)
            .setOnlyAlertOnce(true)
            .addAction(
                Notification.Action.Builder(
                    null,
                    getString(if (paused) R.string.action_resume else R.string.action_pause),
                    serviceIntent(this, if (paused) ACTION_RESUME else ACTION_PAUSE),
                ).build(),
            )
            .addAction(Notification.Action.Builder(null, getString(R.string.action_stop), serviceIntent(this, ACTION_STOP)).build())
            .build()
    }

    private fun megabits(bytesPerSecond: Long) = "%.1f".format(bytesPerSecond * 8 / 1_000_000.0)

    companion object {
        const val ACTION_START = "com.runharvester.node.START"
        const val ACTION_STOP = "com.runharvester.node.STOP"
        const val ACTION_PAUSE = "com.runharvester.node.PAUSE"
        const val ACTION_RESUME = "com.runharvester.node.RESUME"
        const val ACTION_RETRY = "com.runharvester.node.RETRY"

        private const val CHANNEL_ID = "node"
        private const val NOTIFICATION_ID = 1
        // The speed text refreshes at most this often.
        private const val REFRESH_MS = 2_000L
        private const val PAUSE_SECONDS = 3_600L
        // The detail line `stateDetail` gives for a pause the owner asked for.
        private const val MANUAL_PAUSE = "Paused by you"

        private fun serviceIntent(context: Context, action: String): PendingIntent =
            PendingIntent.getService(
                context,
                action.hashCode(),
                Intent(context, NodeService::class.java).setAction(action),
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT,
            )

        /** Turns the node on: the owner's choice is remembered so a kill or reboot brings it back. */
        fun start(context: Context) {
            Prefs.setEnabled(context, true)
            // A start the system refuses (background restrictions) must not crash the caller.
            runCatching { context.startForegroundService(Intent(context, NodeService::class.java).setAction(ACTION_START)) }
        }

        /** Reconnects now. Only meaningful while the service runs; a stopped service is not started by it. */
        fun retry(context: Context) {
            context.startService(Intent(context, NodeService::class.java).setAction(ACTION_RETRY))
        }

        fun stop(context: Context) {
            context.startService(Intent(context, NodeService::class.java).setAction(ACTION_STOP))
        }
    }
}
