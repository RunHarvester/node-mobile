package com.runharvester.node

import android.content.Context
import android.os.Build
import android.provider.Settings
import android.system.Os
import java.io.File

/**
 * The Rust node of this process. The same `librh_node_mobile.so` is used by the Flutter UI through
 * flutter_rust_bridge, so both see one node. The function names are fixed by the JNI exports of `rh-node-mobile`.
 */
object NodeBridge {
    init {
        System.loadLibrary("rh_node_mobile")
    }

    @JvmStatic external fun init(dataDir: String): Boolean

    @JvmStatic external fun start()

    @JvmStatic external fun stop()

    @JvmStatic external fun setPowerStatus(onBattery: Boolean, metered: Boolean)

    @JvmStatic external fun shouldAutostart(): Boolean

    @JvmStatic external fun isSignedIn(): Boolean

    /** Pause for this many seconds. */
    /** The run loop ended on its own (revoked, update required, replaced): nothing is left to keep alive. */
    @JvmStatic external fun hasEnded(): Boolean

    /** "Only while charging" is on, so the phone must be free to sleep on battery. */
    @JvmStatic external fun pausesOnBattery(): Boolean

    @JvmStatic external fun pause(seconds: Long)

    @JvmStatic external fun resume()

    /** `[up, down]` in bytes per second, or null before [init]. */
    @JvmStatic external fun currentSpeed(): LongArray?

    /** Short state name for the notification, e.g. "Sharing" or "Paused". */
    @JvmStatic external fun stateTitle(): String?

    /** Why the node is not sharing, or null. */
    @JvmStatic external fun stateDetail(): String?

    /** Outside cloud backups: the device key must never move to another phone. */
    fun dataDir(context: Context): String {
        // The core names a new node after HOSTNAME; on Android that is the name the owner gave the phone.
        val name = Settings.Global.getString(context.contentResolver, "device_name") ?: Build.MODEL
        if (!name.isNullOrBlank()) runCatching { Os.setenv("HOSTNAME", name, true) }

        return File(context.noBackupFilesDir, "node").absolutePath
    }

    /** Idempotent: a second call returns the existing node. */
    fun ensureInit(context: Context): Boolean = init(dataDir(context))
}
