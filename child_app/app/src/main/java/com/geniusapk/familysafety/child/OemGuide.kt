package com.geniusapk.familysafety.child

import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings

/**
 * Per-brand setup steps for OEM battery killers (Xiaomi, Oppo, Vivo,
 * Realme...). Without autostart + unrestricted battery, Android OEMs
 * silently kill protection and location/geofence alerts stop.
 * Steps are shown in Hindi+English; buttons open the closest settings
 * screen we can reach, falling back to this app's settings page.
 */
object OemGuide {

    data class Guide(
        val brand: String,
        val steps: List<String>,
        val autostartComponents: List<ComponentName>
    )

    fun currentGuide(): Guide {
        val maker = (Build.MANUFACTURER + " " + Build.BRAND).lowercase()
        return when {
            listOf("xiaomi", "redmi", "poco").any { maker.contains(it) } -> Guide(
                brand = "Xiaomi / Redmi / Poco (MIUI/HyperOS)",
                steps = listOf(
                    "Settings → Apps → Family Safety Child → Autostart ON karo. / Turn ON Autostart.",
                    "Settings → Apps → Family Safety Child → Battery saver → No restrictions chuno. / Choose No restrictions.",
                    "Recent apps me app ko long-press karke Lock karo. / Lock the app in Recents.",
                    "Location permission me 'Allow all the time' chuno. / Choose 'Allow all the time' for location."
                ),
                autostartComponents = listOf(
                    ComponentName(
                        "com.miui.securitycenter",
                        "com.miui.permcenter.autostart.AutoStartManagementActivity"
                    )
                )
            )
            maker.contains("samsung") -> Guide(
                brand = "Samsung (One UI)",
                steps = listOf(
                    "Settings → Apps → Family Safety Child → Battery → Unrestricted chuno. / Choose Unrestricted.",
                    "Settings → Battery → Background usage limits → Never sleeping apps me Family Safety Child add karo. / Add the app to Never sleeping apps.",
                    "Recent apps me app icon tap karke 'Keep open' chuno. / Tap the app icon in Recents and choose Keep open.",
                    "Location permission me 'Allow all the time' chuno. / Choose 'Allow all the time' for location."
                ),
                autostartComponents = emptyList()
            )
            listOf("oppo", "realme", "oneplus").any { maker.contains(it) } -> Guide(
                brand = "Oppo / Realme / OnePlus (ColorOS)",
                steps = listOf(
                    "Settings → Apps → Family Safety Child → Battery usage → Allow background activity ON karo. / Allow background activity.",
                    "Settings → Apps → Auto launch (ya Startup manager) me Family Safety Child ON karo. / Turn ON auto-launch for the app.",
                    "Recent apps me app ko lock karo. / Lock the app in Recents.",
                    "Location permission me 'Allow all the time' chuno. / Choose 'Allow all the time' for location."
                ),
                autostartComponents = listOf(
                    ComponentName(
                        "com.coloros.safecenter",
                        "com.coloros.safecenter.permission.startup.StartupAppListActivity"
                    ),
                    ComponentName(
                        "com.oppo.safe",
                        "com.oppo.safe.permission.startup.StartupAppListActivity"
                    )
                )
            )
            listOf("vivo", "iqoo").any { maker.contains(it) } -> Guide(
                brand = "Vivo / iQOO (Funtouch/OriginOS)",
                steps = listOf(
                    "Settings → Battery → Background power consumption management me Family Safety Child ko Allow karo. / Allow background power use.",
                    "iManager → App manager → Autostart manager me Family Safety Child ON karo. / Turn ON autostart in iManager.",
                    "Recent apps me app ko lock karo. / Lock the app in Recents.",
                    "Location permission me 'Allow all the time' chuno. / Choose 'Allow all the time' for location."
                ),
                autostartComponents = listOf(
                    ComponentName(
                        "com.iqoo.secure",
                        "com.iqoo.secure.ui.phoneoptimize.AddWhiteListActivity"
                    ),
                    ComponentName(
                        "com.vivo.permissionmanager",
                        "com.vivo.permissionmanager.activity.BgStartUpManagerActivity"
                    )
                )
            )
            maker.contains("google") || maker.contains("pixel") -> Guide(
                brand = "Pixel / stock Android",
                steps = listOf(
                    "Settings → Apps → Family Safety Child → App battery usage → Unrestricted chuno. / Choose Unrestricted.",
                    "Location permission me 'Allow all the time' chuno. / Choose 'Allow all the time' for location."
                ),
                autostartComponents = emptyList()
            )
            else -> Guide(
                brand = Build.MANUFACTURER.ifBlank { "Android" },
                steps = listOf(
                    "Settings → Apps → Family Safety Child → Battery → Unrestricted / No restrictions chuno. / Choose Unrestricted battery.",
                    "Agar phone me Autostart/Startup manager hai to Family Safety Child ON karo. / Turn ON autostart if your phone has it.",
                    "Recent apps me app ko lock karo. / Lock the app in Recents.",
                    "Location permission me 'Allow all the time' chuno. / Choose 'Allow all the time' for location."
                ),
                autostartComponents = emptyList()
            )
        }
    }

    /** Try brand autostart screens; fall back to this app's settings. */
    fun openAutostart(context: Context) {
        for (component in currentGuide().autostartComponents) {
            try {
                context.startActivity(
                    Intent().setComponent(component)
                        .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                )
                return
            } catch (_: Exception) {
                // Screen not present on this ROM; try next / fallback.
            }
        }
        openAppSettings(context)
    }

    fun openBatterySettings(context: Context) {
        try {
            context.startActivity(
                Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
                    .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        } catch (_: Exception) {
            openAppSettings(context)
        }
    }

    fun openAppSettings(context: Context) {
        context.startActivity(
            Intent(
                Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                Uri.parse("package:${context.packageName}")
            ).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        )
    }
}
