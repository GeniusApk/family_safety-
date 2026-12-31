package com.geniusapk.familysafety.child

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.util.Log
import com.google.android.gms.location.Geofence
import com.google.android.gms.location.GeofencingClient
import com.google.android.gms.location.GeofencingRequest
import com.google.android.gms.location.LocationServices
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.ListenerRegistration
import org.json.JSONObject

/**
 * Home/school geofences. Listens to geofences/{childId}/places (written by
 * the parent app), registers them with GeofencingClient, and caches place
 * names locally so GeofenceReceiver can write a readable alert even offline.
 * Needs background-location permission on Android 10+; without it we log and
 * rely on the permission-health alert instead of crashing.
 */
object GeofenceManager {
    private const val TAG = "GeofenceManager"
    const val PREFS = "family_safety_geofences"
    const val KEY_PLACE_NAMES = "place_names_json"

    private var listener: ListenerRegistration? = null
    private var client: GeofencingClient? = null

    fun start(context: Context) {
        val identity = DeviceIdentity.load(context) ?: return
        if (!FirebaseSync.isConfigured(context)) return
        listener?.remove()
        listener = FirebaseFirestore.getInstance()
            .collection("geofences/${identity.childId}/places")
            .addSnapshotListener { snapshot, error ->
                if (error != null) {
                    Log.w(TAG, "Geofence listener error: ${error.message}")
                    return@addSnapshotListener
                }
                val places = snapshot?.documents?.mapNotNull { doc ->
                    val data = doc.data ?: return@mapNotNull null
                    Place(
                        id = doc.id,
                        name = data["name"]?.toString() ?: "Place",
                        lat = (data["lat"] as? Number)?.toDouble() ?: return@mapNotNull null,
                        lng = (data["lng"] as? Number)?.toDouble() ?: return@mapNotNull null,
                        radiusMeters = ((data["radiusMeters"] as? Number)?.toFloat() ?: 200f)
                            .coerceIn(50f, 5000f),
                        alertOnEnter = data["alertOnEnter"] as? Boolean ?: true,
                        alertOnExit = data["alertOnExit"] as? Boolean ?: true
                    )
                } ?: emptyList()
                register(context, places)
            }
    }

    private data class Place(
        val id: String,
        val name: String,
        val lat: Double,
        val lng: Double,
        val radiusMeters: Float,
        val alertOnEnter: Boolean,
        val alertOnExit: Boolean
    )

    private fun pendingIntent(context: Context): PendingIntent {
        val intent = Intent(context, GeofenceReceiver::class.java)
        // Geofencing requires a mutable PendingIntent so the system can fill
        // in the transition extras.
        return PendingIntent.getBroadcast(
            context,
            2001,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_MUTABLE
        )
    }

    private fun register(context: Context, places: List<Place>) {
        // Cache id -> name for the receiver.
        val names = JSONObject()
        places.forEach { names.put(it.id, it.name) }
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit().putString(KEY_PLACE_NAMES, names.toString()).apply()

        val geofencingClient = client
            ?: LocationServices.getGeofencingClient(context).also { client = it }
        val pi = pendingIntent(context)
        geofencingClient.removeGeofences(pi)

        if (places.isEmpty()) return
        if (!LocationSync.hasBackgroundLocation(context)) {
            Log.w(TAG, "Background location not granted; geofences not registered")
            if (AlertWriter.shouldSend(context, "bg_location_off", 24 * 60 * 60 * 1000L)) {
                AlertWriter.write(
                    context,
                    "permission_off",
                    "Background location band hai — ghar/school alerts nahi aayenge / " +
                        "Background location is off, place alerts will not work"
                )
            }
            return
        }

        val geofences = places.map { place ->
            var transitions = 0
            if (place.alertOnEnter) transitions = transitions or Geofence.GEOFENCE_TRANSITION_ENTER
            if (place.alertOnExit) transitions = transitions or Geofence.GEOFENCE_TRANSITION_EXIT
            if (transitions == 0) {
                transitions = Geofence.GEOFENCE_TRANSITION_ENTER or Geofence.GEOFENCE_TRANSITION_EXIT
            }
            Geofence.Builder()
                .setRequestId(place.id)
                .setCircularRegion(place.lat, place.lng, place.radiusMeters)
                .setExpirationDuration(Geofence.NEVER_EXPIRE)
                .setTransitionTypes(transitions)
                .setNotificationResponsiveness(60 * 1000)
                .build()
        }
        val request = GeofencingRequest.Builder()
            .setInitialTrigger(GeofencingRequest.INITIAL_TRIGGER_ENTER)
            .addGeofences(geofences)
            .build()
        try {
            geofencingClient.addGeofences(request, pi)
                .addOnSuccessListener { Log.i(TAG, "Registered ${geofences.size} geofences") }
                .addOnFailureListener { e -> Log.w(TAG, "Geofence register failed: ${e.message}") }
        } catch (e: SecurityException) {
            Log.w(TAG, "Geofence permission missing: ${e.message}")
        }
    }

    fun placeName(context: Context, placeId: String): String {
        val json = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getString(KEY_PLACE_NAMES, null) ?: return "Place"
        return try {
            JSONObject(json).optString(placeId, "Place")
        } catch (e: Exception) {
            "Place"
        }
    }
}
