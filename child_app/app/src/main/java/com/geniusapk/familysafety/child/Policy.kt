package com.geniusapk.familysafety.child

import java.util.Calendar

/**
 * Parent-set rules, stored locally so enforcement works offline.
 * Synced from Firestore (policies/{childId}) by FirebaseSync; defaults keep
 * the scaffold safe before pairing.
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

    fun activeDowntime(now: Calendar = Calendar.getInstance()): DowntimeWindow? =
        downtime.firstOrNull { it.isActive(now) }

    fun shouldBlock(
        packageName: String,
        usedMinutesToday: Int,
        now: Calendar = Calendar.getInstance()
    ): Boolean {
        if (isAlwaysAllowed(packageName)) return false
        if (instantBlock) return true
        if (activeDowntime(now) != null) return true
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
) {
    /**
     * Active if today is a selected day and the current time is inside the
     * window. Windows that cross midnight (e.g. 22:00-06:00 bedtime) are
     * supported: they are active late on a selected day and early the next.
     */
    fun isActive(now: Calendar): Boolean {
        // Calendar: Sunday=1..Saturday=7 -> convert to Monday=1..Sunday=7.
        val today = ((now.get(Calendar.DAY_OF_WEEK) + 5) % 7) + 1
        val yesterday = if (today == 1) 7 else today - 1
        val minute = now.get(Calendar.HOUR_OF_DAY) * 60 + now.get(Calendar.MINUTE)

        return if (startMinuteOfDay <= endMinuteOfDay) {
            today in daysOfWeek && minute in startMinuteOfDay until endMinuteOfDay
        } else {
            (today in daysOfWeek && minute >= startMinuteOfDay) ||
                (yesterday in daysOfWeek && minute < endMinuteOfDay)
        }
    }
}
