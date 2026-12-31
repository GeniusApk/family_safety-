package com.geniusapk.familysafety.child

import android.content.Context
import android.util.Log
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore

/**
 * Writes parent-visible alert documents to alerts/{familyId}/items.
 * Alerts are transparent safety events only (geofence, SOS, new app,
 * permission off, low battery) — never message or notification content.
 * No-ops before pairing / Firebase setup.
 */
object AlertWriter {
    private const val TAG = "AlertWriter"
    private const val PREFS = "family_safety_alerts"

    fun write(
        context: Context,
        type: String,
        message: String,
        extra: Map<String, Any?> = emptyMap()
    ) {
        val identity = DeviceIdentity.load(context) ?: return
        if (!FirebaseSync.isConfigured(context)) return
        if (FirebaseAuth.getInstance().currentUser == null) return
        val data = mutableMapOf<String, Any?>(
            "type" to type,
            "childId" to identity.childId,
            "message" to message,
            "createdAt" to FieldValue.serverTimestamp(),
            "read" to false
        )
        data.putAll(extra)
        FirebaseFirestore.getInstance()
            .collection("alerts/${identity.familyId}/items")
            .add(data)
            .addOnFailureListener { e -> Log.w(TAG, "Alert write failed: ${e.message}") }
    }

    /** True at most once per [intervalMs] for [key]; used to avoid alert spam. */
    fun shouldSend(context: Context, key: String, intervalMs: Long): Boolean {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val last = prefs.getLong(key, 0L)
        val now = System.currentTimeMillis()
        if (now - last < intervalMs) return false
        prefs.edit().putLong(key, now).apply()
        return true
    }
}
