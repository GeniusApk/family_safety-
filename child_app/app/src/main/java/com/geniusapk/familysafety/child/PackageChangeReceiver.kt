package com.geniusapk.familysafety.child

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log

/**
 * Detects newly installed/removed apps.
 * Phase 2 sends a parent alert through Firestore + FCM.
 */
class PackageChangeReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val packageName = intent?.data?.schemeSpecificPart ?: return
        when (intent.action) {
            Intent.ACTION_PACKAGE_ADDED -> {
                if (intent.getBooleanExtra(Intent.EXTRA_REPLACING, false)) return
                Log.i(TAG, "New app installed: $packageName")
                // TODO Phase 2: write alert document for parent.
            }
            Intent.ACTION_PACKAGE_REMOVED -> {
                if (intent.getBooleanExtra(Intent.EXTRA_REPLACING, false)) return
                Log.i(TAG, "App removed: $packageName")
                // TODO Phase 2: write alert document for parent.
            }
        }
    }

    companion object {
        private const val TAG = "PackageChangeReceiver"
    }
}
