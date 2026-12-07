package com.runharvester.node

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.service.quicksettings.TileService

/** Quick Settings tile: turns the node on and off from the shade. */
class NodeTileService : TileService() {
    override fun onStartListening() = refresh()

    override fun onClick() {
        NodeBridge.ensureInit(this)

        when {
            !NodeBridge.isSignedIn() -> openApp()
            Prefs.enabled(this) -> NodeService.stop(this)
            else -> NodeService.start(this)
        }

        refresh()
    }

    private fun refresh() {
        val tile = qsTile ?: return

        NodeBridge.ensureInit(this)

        tile.state = when {
            !NodeBridge.isSignedIn() -> Tile.STATE_UNAVAILABLE
            Prefs.enabled(this) -> Tile.STATE_ACTIVE
            else -> Tile.STATE_INACTIVE
        }
        tile.updateTile()
    }

    private fun openApp() {
        val launch = packageManager.getLaunchIntentForPackage(packageName)?.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK) ?: return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startActivityAndCollapse(PendingIntent.getActivity(this, 0, launch, PendingIntent.FLAG_IMMUTABLE))
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(launch)
        }
    }
}
