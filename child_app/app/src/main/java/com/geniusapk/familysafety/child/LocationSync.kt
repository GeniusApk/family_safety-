package com.geniusapk.familysafety.child

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.location.Location
import android.os.Looper
import android.util.Log
import androidx.core.content.ContextCompat
import com.google.android.gms.location.FusedLocationProviderClient
import com.google.android.gms.location.LocationCallback
import com.google.android.gms.location.LocationRequest
import com.google.android.gms.location.LocationResult
import com.google.android.gms.location.LocationServices
import com.google.android.gms.location.Priority
import com.google.android.gms.tasks.CancellationTokenSource
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore

/**
 * Phase 2 location sharing — disclosed in the child UI and in the
 * persistent ProtectionService notification ("location sharing is active").
 *
 * Balanced-power updates every ~5 minutes / 100 m while paired. Points go to
 * locations/{childId}/points (auto-deleted after 30 days by Cloud Function)
 * and the latest point is mirrored onto devices/{deviceId}.lastLocation so
 * the parent dashboard can show it without a query.
 */
object LocationSync {
    private const val TAG = "LocationSync"
    private const val PREFS = "family_safety_location"
    private const val MIN_UPLOAD_GAP_MS = 4 * 60 * 1000L
    private const val MIN_UPLOAD_DISTANCE_M = 100f

    private var client: FusedLocationProviderClient? = null
    private var callback: LocationCallback? = null
    private var lastUploaded: Location? = null
    private var lastUploadAtMs = 0L

    fun hasLocationPermission(context: Context): Boolean {
        val fine = ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_FINE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        val coarse = ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_COARSE_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
        return fine || coarse
    }

    fun hasBackgroundLocation(context: Context): Boolean {
        if (android.os.Build.VERSION.SDK_INT < 29) return hasLocationPermission(context)
        return ContextCompat.checkSelfPermission(
            context, Manifest.permission.ACCESS_BACKGROUND_LOCATION
        ) == PackageManager.PERMISSION_GRANTED
    }

    /** Start balanced-power updates. Safe to call repeatedly. */
    fun start(context: Context) {
        if (DeviceIdentity.load(context) == null) return
        if (!hasLocationPermission(context)) {
            // Tell the parent once a day, not on every service start.
            if (AlertWriter.shouldSend(context, "location_permission_off", 24 * 60 * 60 * 1000L)) {
                AlertWriter.write(
                    context,
                    "permission_off",
                    "Location permission band hai / Location permission is off"
                )
            }
            return
        }
        if (callback != null) return
        val fused = LocationServices.getFusedLocationProviderClient(context)
        client = fused
        val request = LocationRequest.Builder(
            Priority.PRIORITY_BALANCED_POWER_ACCURACY,
            5 * 60 * 1000L
        )
            .setMinUpdateIntervalMillis(60 * 1000L)
            .setMinUpdateDistanceMeters(MIN_UPLOAD_DISTANCE_M)
            .build()
        val cb = object : LocationCallback() {
            override fun onLocationResult(result: LocationResult) {
                result.lastLocation?.let { upload(context, it, force = false) }
            }
        }
        callback = cb
        try {
            fused.requestLocationUpdates(request, cb, Looper.getMainLooper())
            // Seed one point immediately so the parent sees something fast.
            requestSingleUpdate(context)
        } catch (e: SecurityException) {
            Log.w(TAG, "Location permission missing: ${e.message}")
            callback = null
        }
    }

    fun stop(context: Context) {
        val cb = callback ?: return
        client?.removeLocationUpdates(cb)
        callback = null
    }

    /** One fresh fix now — parent refresh request or SOS. */
    fun requestSingleUpdate(
        context: Context,
        onLocation: ((Location?) -> Unit)? = null
    ) {
        if (!hasLocationPermission(context)) {
            onLocation?.invoke(null)
            return
        }
        val fused = client
            ?: LocationServices.getFusedLocationProviderClient(context).also { client = it }
        try {
            fused.getCurrentLocation(
                Priority.PRIORITY_HIGH_ACCURACY,
                CancellationTokenSource().token
            ).addOnSuccessListener { location ->
                if (location != null) {
                    upload(context, location, force = true)
                    onLocation?.invoke(location)
                } else {
                    fused.lastLocation.addOnSuccessListener { last ->
                        if (last != null) upload(context, last, force = true)
                        onLocation?.invoke(last)
                    }.addOnFailureListener { onLocation?.invoke(null) }
                }
            }.addOnFailureListener { onLocation?.invoke(null) }
        } catch (e: SecurityException) {
            Log.w(TAG, "Location permission missing: ${e.message}")
            onLocation?.invoke(null)
        }
    }

    private fun upload(context: Context, location: Location, force: Boolean) {
        val identity = DeviceIdentity.load(context) ?: return
        if (!FirebaseSync.isConfigured(context)) return
        if (FirebaseAuth.getInstance().currentUser == null) return

        val now = System.currentTimeMillis()
        if (!force) {
            val movedEnough = lastUploaded?.let {
                it.distanceTo(location) >= MIN_UPLOAD_DISTANCE_M
            } ?: true
            if (!movedEnough && now - lastUploadAtMs < MIN_UPLOAD_GAP_MS) return
            if (now - lastUploadAtMs < 60 * 1000L) return
        }
        lastUploaded = location
        lastUploadAtMs = now

        val point = mapOf<String, Any?>(
            "familyId" to identity.familyId,
            "childId" to identity.childId,
            "lat" to location.latitude,
            "lng" to location.longitude,
            "accuracyMeters" to location.accuracy.toDouble(),
            "recordedAt" to FieldValue.serverTimestamp()
        )
        val db = FirebaseFirestore.getInstance()
        db.collection("locations/${identity.childId}/points")
            .add(point)
            .addOnFailureListener { e -> Log.w(TAG, "Location upload failed: ${e.message}") }
        db.document("devices/${identity.deviceId}")
            .update(
                mapOf(
                    "lastLocation" to point,
                    "lastSeenAt" to FieldValue.serverTimestamp()
                )
            )
            .addOnFailureListener { e -> Log.w(TAG, "lastLocation update failed: ${e.message}") }
    }
}
