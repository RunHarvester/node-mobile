package com.runharvester.node

import android.app.Activity
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.InstallStateUpdatedListener
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.InstallStatus
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.plugin.common.MethodChannel

/**
 * Google Play In-App Updates, flexible flow: the only way this app updates itself. Off Google Play (a sideloaded or
 * store-less build) or on any API error everything reports "nothing to do", silently.
 */
class AppUpdater(private val activity: Activity) {
    private val manager by lazy { AppUpdateManagerFactory.create(activity) }
    private var pendingDownload: MethodChannel.Result? = null

    private val listener = InstallStateUpdatedListener { state ->
        when (state.installStatus()) {
            InstallStatus.DOWNLOADED -> finishDownload(true)
            InstallStatus.FAILED, InstallStatus.CANCELED -> finishDownload(false)
            else -> Unit
        }
    }

    @Suppress("DEPRECATION")
    private fun fromPlay() = activity.packageManager.getInstallerPackageName(activity.packageName) == PLAY_STORE

    /** `available`, `downloaded` (waiting for a restart) or `none`. */
    fun check(result: MethodChannel.Result) {
        if (!fromPlay()) return result.success(NONE)

        runCatching {
            manager.appUpdateInfo
                .addOnSuccessListener { info ->
                    result.success(
                        when {
                            info.installStatus() == InstallStatus.DOWNLOADED -> DOWNLOADED
                            info.updateAvailability() == UpdateAvailability.UPDATE_AVAILABLE &&
                                info.isUpdateTypeAllowed(AppUpdateType.FLEXIBLE) -> AVAILABLE
                            else -> NONE
                        },
                    )
                }
                .addOnFailureListener { result.success(NONE) }
        }.onFailure { result.success(NONE) }
    }

    /** Asks Play to download the update; completes with `true` once it is ready to install, `false` otherwise. */
    fun download(result: MethodChannel.Result) {
        if (!fromPlay() || pendingDownload != null) return result.success(false)

        runCatching {
            manager.appUpdateInfo
                .addOnSuccessListener { info ->
                    val started = runCatching {
                        pendingDownload = result
                        manager.registerListener(listener)
                        manager.startUpdateFlowForResult(
                            info,
                            activity,
                            AppUpdateOptions.newBuilder(AppUpdateType.FLEXIBLE).build(),
                            REQUEST,
                        )
                    }.getOrDefault(false)

                    if (!started) finishDownload(false)
                }
                .addOnFailureListener { finishDownload(false, result) }
        }.onFailure { finishDownload(false, result) }
    }

    /** Installs the downloaded update; Play restarts the app. */
    fun install(result: MethodChannel.Result) {
        runCatching { manager.completeUpdate() }
        result.success(null)
    }

    /** The user closed Play's consent dialog without agreeing. */
    fun onActivityResult(requestCode: Int, resultCode: Int) {
        if (requestCode == REQUEST && resultCode != Activity.RESULT_OK) finishDownload(false)
    }

    private fun finishDownload(ok: Boolean, result: MethodChannel.Result? = pendingDownload) {
        runCatching { manager.unregisterListener(listener) }
        pendingDownload = null
        result?.success(ok)
    }

    private companion object {
        const val PLAY_STORE = "com.android.vending"
        const val REQUEST = 2
        const val NONE = "none"
        const val AVAILABLE = "available"
        const val DOWNLOADED = "downloaded"
    }
}
