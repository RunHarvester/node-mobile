package com.runharvester.node

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

/** Starts the node after a reboot, only for a signed-in owner who turned autostart on. */
class BootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        if (intent.action != Intent.ACTION_BOOT_COMPLETED) return

        if (NodeBridge.ensureInit(context) && NodeBridge.shouldAutostart()) {
            NodeService.start(context)
        }
    }
}
