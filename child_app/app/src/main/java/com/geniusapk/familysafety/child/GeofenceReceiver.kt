package com.geniusapk.familysafety.child

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.util.Log
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingEvent
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore

/**
 * Receives home/school enter/exit transitions, writes a parent alert and
 * updates devices/{deviceId}.lastPlace. Location sharing is disclosed in
 * the child UI and persistent notification.
 */
class GeofenceReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent?) {
        val event = GeofencingEvent.fromIntent(intent ?: return) ?: return
        if (event.hasError()) {
            Log.w(TAG, "Geofence error code ${event.errorCode}")
            return
        }
        val identity = DeviceIdentity.load(context) ?: return
        val entered = event.geofenceTransition == Geofence.GEOFENCE_TRANSITION_ENTER
        val exited = event.geofenceTransition == Geofence.GEOFENCE_TRANSITION_EXIT
        if (!entered && !exited) return

        for (geofence in event.triggeringGeofences ?: emptyList()) {
            val name = GeofenceManager.placeName(context, geofence.requestId)
            if (entered) {
                AlertWriter.write(
                    context,
                    "geofence_enter",
                    "$name pahunch gaya / Arrived at $name",
                    mapOf("placeId" to geofence.requestId, "placeName" to name)
                )
                updateLastPlace(context, identity.deviceId, name)
            } else {
                AlertWriter.write(
                    context,
                    "geofence_exit",
                    "$name se nikla / Left $name",
                    mapOf("placeId" to geofence.requestId, "placeName" to name)
                )
                updateLastPlace(context, identity.deviceId, null)
            }
        }
        // Fresh point so the parent map matches the alert.
        LocationSync.requestSingleUpdate(context)
    }

    private fun updateLastPlace(context: Context, deviceId: String, place: String?) {
        if (!FirebaseSync.isConfigured(context)) return
        FirebaseFirestore.getInstance()
            .document("devices/$deviceId")
            .update(
                mapOf<String, Any?>(
                    "lastPlace" to place,
                    "lastSeenAt" to FieldValue.serverTimestamp()
                )
            )
            .addOnFailureListener { e -> Log.w(TAG, "lastPlace update failed: ${e.message}") }
    }

    companion object {
        private const val TAG = "GeofenceReceiver"
    }
}
