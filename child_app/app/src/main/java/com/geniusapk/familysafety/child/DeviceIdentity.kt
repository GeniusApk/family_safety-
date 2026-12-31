package com.geniusapk.familysafety.child

import android.content.Context

/**
 * Local record of pairing: which family/child/device this phone belongs to.
 * Set once by the redeemPairingCode flow; cleared on unpair.
 * The actual credential is the Firebase custom-token session, whose claims
 * (familyId/childId/deviceId) are enforced by Firestore rules.
 */
object DeviceIdentity {
    private const val PREFS = "family_safety_identity"
    private const val KEY_FAMILY_ID = "family_id"
    private const val KEY_CHILD_ID = "child_id"
    private const val KEY_DEVICE_ID = "device_id"

    data class Identity(
        val familyId: String,
        val childId: String,
        val deviceId: String
    )

    fun save(context: Context, identity: Identity) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putString(KEY_FAMILY_ID, identity.familyId)
            .putString(KEY_CHILD_ID, identity.childId)
            .putString(KEY_DEVICE_ID, identity.deviceId)
            .apply()
    }

    fun load(context: Context): Identity? {
        val prefs = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
        val familyId = prefs.getString(KEY_FAMILY_ID, null) ?: return null
        val childId = prefs.getString(KEY_CHILD_ID, null) ?: return null
        val deviceId = prefs.getString(KEY_DEVICE_ID, null) ?: return null
        return Identity(familyId, childId, deviceId)
    }

    fun isPaired(context: Context): Boolean = load(context) != null

    fun clear(context: Context) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .clear()
            .apply()
    }
}
