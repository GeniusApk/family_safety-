package com.geniusapk.familysafety.child

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Detects newly installed/removed apps and writes a parent alert
 * (Firestore + FCM via the notifyParentOnAlert function). Only the app
 * name/package is sent — never any content from inside the app.
 */
class PackageChangeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val packageName = intent?.data?.schemeSpecificPart ?: return
        when (intent.action) {
            Intent.ACTION_PACKAGE_ADDED -> {
                if (intent.getBooleanExtra(Intent.EXTRA_REPLACING, false)) return
                Log.i(TAG, "New app installed: $packageName")
                if (packageName != context.packageName) {
                    AlertWriter.write(
                        context,
                        "new_app",
                        "Naya app install hua: ${appLabel(context, packageName)} / " +
                            "New app installed: ${appLabel(context, packageName)}",
                        mapOf("packageName" to packageName)
                    )
                }
            }
            Intent.ACTION_PACKAGE_REMOVED -> {
                if (intent.getBooleanExtra(Intent.EXTRA_REPLACING, false)) return
                Log.i(TAG, "App removed: $packageName")
                AlertWriter.write(
                    context,
                    "app_removed",
                    "App hataya gaya: $packageName / App removed: $packageName",
                    mapOf("packageName" to packageName)
                )
            }
        }
    }

    private fun appLabel(context: Context, packageName: String): String {
        return try {
            val pm = context.packageManager
            pm.getApplicationLabel(pm.getApplicationInfo(packageName, 0)).toString()
        } catch (e: Exception) {
            packageName
        }
    }

    companion object {
        private const val TAG = "PackageChangeReceiver"
    }
}
