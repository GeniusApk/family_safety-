package com.geniusapk.familysafety.child

import android.content.Context
import org.json.JSONObject

/** Persists the latest policy on-device for offline enforcement. */
object PolicyStore {
    private const val PREFS = "family_safety_policy"
    private const val KEY_POLICY_JSON = "policy_json"

    fun save(context: Context, policyJson: String) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_POLICY_JSON, policyJson)
            .apply()
    }

    fun load(context: Context): Policy {
        val json = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_POLICY_JSON, null) ?: return Policy()
        return try {
            val obj = JSONObject(json)
            val limits = mutableMapOf<String, Int>()
            obj.optJSONObject("appLimitsMinutes")?.let { limitsObj ->
                limitsObj.keys().forEach { pkg -> limits[pkg] = limitsObj.optInt(pkg) }
            }
            Policy(
                version = obj.optLong("version"),
                appLimitsMinutes = limits,
                blockedApps = obj.optJSONArray("blockedApps")?.let { arr ->
                    (0 until arr.length()).map { arr.optString(it) }.toSet()
                } ?: emptySet(),
                instantBlock = obj.optBoolean("instantBlock")
            )
        } catch (e: Exception) {
            Policy()
        }
    }
}
