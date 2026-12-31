package com.geniusapk.familysafety.child

import android.app.usage.UsageStatsManager
import android.content.Context
import java.util.Calendar

/** Reads per-app foreground time for today using UsageStatsManager. */
object UsageTracker {

    fun usedMinutesToday(context: Context, packageName: String): Int {
        return usageMinutesToday(context)[packageName] ?: 0
    }

    fun usageMinutesToday(context: Context): Map<String, Int> {
        val manager = context.getSystemService(Context.USAGE_STATS_SERVICE)
            as? UsageStatsManager ?: return emptyMap()

        val start = Calendar.getInstance().apply {
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        val now = System.currentTimeMillis()

        val stats = manager.queryUsageStats(
            UsageStatsManager.INTERVAL_DAILY, start, now
        ) ?: return emptyMap()

        return stats
            .filter { it.totalTimeInForeground > 0 }
            .groupBy { it.packageName }
            .mapValues { (_, list) ->
                (list.sumOf { it.totalTimeInForeground } / 60_000L).toInt()
            }
    }
}
