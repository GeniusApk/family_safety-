package com.geniusapk.familysafety.child

import android.Manifest
import android.app.AppOpsManager
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.PowerManager
import android.provider.Settings
import androidx.core.content.ContextCompat

/** Checks whether the permissions protection depends on are still granted. */
object PermissionHealth {

    data class Health(
        val usageAccess: Boolean,
        val accessibility: Boolean,
        val overlay: Boolean,
        val location: Boolean,
        val backgroundLocation: Boolean,
        val notifications: Boolean,
        val batteryExemption: Boolean
    ) {
        val allOk: Boolean
            get() = usageAccess && accessibility && overlay && location &&
                backgroundLocation && notifications && batteryExemption

        /** Map written to devices/{deviceId}.permissionHealth for the parent. */
        fun toMap(): Map<String, Boolean> = mapOf(
            "usageAccess" to usageAccess,
            "accessibility" to accessibility,
            "overlay" to overlay,
            "location" to location,
            "backgroundLocation" to backgroundLocation,
            "notifications" to notifications,
            "batteryExemption" to batteryExemption
        )
    }

    fun check(context: Context): Health {
        return Health(
            usageAccess = hasUsageAccess(context),
            accessibility = isAccessibilityEnabled(context),
            overlay = Settings.canDrawOverlays(context),
            location = hasLocationPermission(context),
            backgroundLocation = LocationSync.hasBackgroundLocation(context),
            notifications = hasNotificationPermission(context),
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

    private fun isAccessibilityEnabled(context: Context): Boolean {
        val expected = ComponentName(context, AppDetectionService::class.java)
        val enabled = Settings.Secure.getString(
            context.contentResolver,
            Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
        ) ?: return false
        return enabled.split(':').any {
            ComponentName.unflattenFromString(it) == expected
        }
    }

    private fun hasLocationPermission(context: Context): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    private fun hasNotificationPermission(context: Context): Boolean {
        if (Build.VERSION.SDK_INT < 33) return true
        return ContextCompat.checkSelfPermission(
            context, Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun isIgnoringBatteryOptimizations(context: Context): Boolean {
        val power = context.getSystemService(Context.POWER_SERVICE) as PowerManager
        return power.isIgnoringBatteryOptimizations(context.packageName)
    }
}
