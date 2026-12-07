package com.runharvester.node

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.net.ConnectivityManager
import android.net.Network
import android.os.BatteryManager

/**
 * Tells the Rust core whether the phone is charging and whether the connection is metered,
 * so `pause_on_battery` and `pause_on_metered` mean something on Android.
 */
class PowerMonitor(private val context: Context, private val onCharging: (Boolean) -> Unit) {
    private var started = false
    private val connectivity = context.getSystemService(ConnectivityManager::class.java)

    private val powerReceiver = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) = push()
    }

    private val networkCallback = object : ConnectivityManager.NetworkCallback() {
        override fun onAvailable(network: Network) = push()

        override fun onLost(network: Network) = push()

        override fun onCapabilitiesChanged(network: Network, capabilities: android.net.NetworkCapabilities) = push()
    }

    fun start() {
        // A second ACTION_START must not register the same NetworkCallback twice (that throws).
        if (started) return
        started = true

        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_POWER_CONNECTED)
            addAction(Intent.ACTION_POWER_DISCONNECTED)
        }

        context.registerReceiver(powerReceiver, filter)
        connectivity.registerDefaultNetworkCallback(networkCallback)
        push()
    }

    fun stop() {
        started = false
        runCatching { context.unregisterReceiver(powerReceiver) }
        runCatching { connectivity.unregisterNetworkCallback(networkCallback) }
    }

    private fun push() {
        // The sticky ACTION_BATTERY_CHANGED answers "plugged in?" without waiting for an event.
        val battery = context.registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val charging = (battery?.getIntExtra(BatteryManager.EXTRA_PLUGGED, 0) ?: 0) != 0

        NodeBridge.setPowerStatus(onBattery = !charging, metered = connectivity.isActiveNetworkMetered)
        onCharging(charging)
    }
}
