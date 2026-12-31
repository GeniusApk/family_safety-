package com.geniusapk.familysafety.child

import android.app.AppOpsManager
import android.content.Context
import android.os.Build
import android.os.PowerManager
import android.provider.Settings

/** Checks whether the permissions protection depends on are still granted. */
object PermissionHealth {

    data class Health(
        val usageAccess: Boolean,
        val overlay: Boolean,
        val batteryExemption: Boolean
    ) {
        val allOk: Boolean get() = usageAccess && overlay && batteryExemption
    }

    fun check(context: Context): Health {
        return Health(
            usageAccess = hasUsageAccess(context),
            overlay = Settings.canDrawOverlays(context),
            batteryExemption = isIgnoringBatteryOptimizations(context)
        )
    }

    private fun hasUsageAccess(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                context.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS,
                android.os.Process.myUid(),
                context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    private fun isIgnoringBatteryOptimizations(context: Context): Boolean {
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        return power.isIgnoringBatteryOptimizations(context.packageName)
    }
}
