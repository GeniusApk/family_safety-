package com.geniusapk.familysafety.child

/**
 * Parent-set rules, stored locally so enforcement works offline.
 * Synced from Firestore in Phase 1; defaults keep the scaffold safe.
 */
data class Policy(
    val version: Long = 0,
    val appLimitsMinutes: Map<String, Int> = emptyMap(),
    val blockedApps: Set<String> = emptySet(),
    val alwaysAllowedApps: Set<String> = setOf(
        "com.geniusapk.familysafety.child",
        "com.android.dialer",
        "com.google.android.dialer"
    ),
    val downtime: List<DowntimeWindow> = emptyList(),
    val instantBlock: Boolean = false
) {
    fun isAlwaysAllowed(packageName: String): Boolean =
        packageName in alwaysAllowedApps

    fun shouldBlock(packageName: String, usedMinutesToday: Int): Boolean {
        if (isAlwaysAllowed(packageName)) return false
        if (instantBlock) return true
        if (packageName in blockedApps) return true
        val limit = appLimitsMinutes[packageName] ?: return false
        return usedMinutesToday >= limit
    }
}

data class DowntimeWindow(
    val name: String,
    val daysOfWeek: Set<Int>, // 1 = Monday .. 7 = Sunday
    val startMinuteOfDay: Int,
    val endMinuteOfDay: Int
)
