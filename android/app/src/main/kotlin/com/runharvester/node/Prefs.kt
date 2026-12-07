package com.runharvester.node

import android.content.Context

/** The few flags only the Android side needs; everything else lives in the core's settings. */
object Prefs {
    private const val FILE = "node"
    private const val ENABLED = "enabled"
    private const val STARTED_AT = "started_at"
    private const val MODE_SEEN = "mode_seen"
    private const val BATTERY_ASKED = "battery_asked"
    private const val NOTIFICATIONS_ASKED = "notifications_asked"

    private fun prefs(context: Context) = context.getSharedPreferences(FILE, Context.MODE_PRIVATE)

    /** The owner turned the node on and has not turned it off. */
    fun enabled(context: Context) = prefs(context).getBoolean(ENABLED, false)

    fun setEnabled(context: Context, value: Boolean) = prefs(context).edit().putBoolean(ENABLED, value).apply()

    /** When the current run of the node began (epoch ms), 0 when it is off. */
    fun startedAt(context: Context) = prefs(context).getLong(STARTED_AT, 0L)

    fun setStartedAt(context: Context, value: Long) = prefs(context).edit().putLong(STARTED_AT, value).apply()

    /** The first-run "who can use this node?" step has been shown. */
    fun modeSeen(context: Context) = prefs(context).getBoolean(MODE_SEEN, false)

    fun setModeSeen(context: Context) = prefs(context).edit().putBoolean(MODE_SEEN, true).apply()

    /** The battery-exemption prompt is shown once. */
    fun batteryAsked(context: Context) = prefs(context).getBoolean(BATTERY_ASKED, false)

    fun setBatteryAsked(context: Context) = prefs(context).edit().putBoolean(BATTERY_ASKED, true).apply()

    /** The notification permission prompt is shown once. */
    fun notificationsAsked(context: Context) = prefs(context).getBoolean(NOTIFICATIONS_ASKED, false)

    fun setNotificationsAsked(context: Context) = prefs(context).edit().putBoolean(NOTIFICATIONS_ASKED, true).apply()
}
