package com.geniusapk.familysafety.child

import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.os.BatteryManager
import android.os.Build
import android.util.Log
import com.google.firebase.FirebaseApp
import com.google.firebase.auth.FirebaseAuth
import com.google.firebase.firestore.FieldValue
import com.google.firebase.firestore.FirebaseFirestore
import com.google.firebase.firestore.ListenerRegistration
import com.google.firebase.functions.FirebaseFunctions
import com.google.firebase.messaging.FirebaseMessaging
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/**
 * Phase 1 cloud sync for the child phone.
 *
 * - Pairing: anonymous sign-in -> redeemPairingCode Cloud Function ->
 *   custom token with family/child/device claims -> ids stored locally.
 * - Policy: Firestore listener on policies/{childId} saves every version
 *   into PolicyStore so enforcement keeps working offline.
 * - Upload: today's per-app usage, battery and permission health heartbeat.
 *
 * Everything is visible to the child: persistent notification, no content
 * reading, no hidden mode. If google-services.json is missing, every entry
 * point fails gracefully and the UI shows a setup-needed message.
 */
object FirebaseSync {
    private const val TAG = "FirebaseSync"
    private var policyListener: ListenerRegistration? = null

    /** True when Firebase config exists and the SDK initialized. */
    fun isConfigured(context: Context): Boolean {
        return try {
            FirebaseApp.initializeApp(context) != null
        } catch (e: Exception) {
            Log.w(TAG, "Firebase not configured: ${e.message}")
            false
        }
    }

    /**
     * Redeem the parent's 6-digit code and bind this phone.
     * [onResult] receives (success, message for the UI).
     */
    fun pairWithCode(
        context: Context,
        code: String,
        onResult: (Boolean, String) -> Unit
    ) {
        if (!isConfigured(context)) {
            onResult(false, "Firebase setup baki hai. Parent se setup complete karwayein.")
            return
        }
        val auth = FirebaseAuth.getInstance()
        val signIn: () -> Unit = {
            val payload = hashMapOf(
                "code" to code,
                "device" to hashMapOf(
                    "model" to "${Build.MANUFACTURER} ${Build.MODEL}",
                    "androidVersion" to Build.VERSION.RELEASE,
                    "appVersion" to appVersion(context)
                )
            )
            FirebaseFunctions.getInstance()
                .getHttpsCallable("redeemPairingCode")
                .call(payload)
                .addOnSuccessListener { result ->
                    @Suppress("UNCHECKED_CAST")
                    val data = result.getData() as? Map<String, Any?>
                    val customToken = data?.get("customToken") as? String
                    val familyId = data?.get("familyId") as? String
                    val childId = data?.get("childId") as? String
                    val deviceId = data?.get("deviceId") as? String
                    if (customToken == null || familyId == null ||
                        childId == null || deviceId == null
                    ) {
                        onResult(false, "Pairing failed: bad server response.")
                        return@addOnSuccessListener
                    }
                    auth.signInWithCustomToken(customToken)
                        .addOnSuccessListener {
                            DeviceIdentity.save(
                                context,
                                DeviceIdentity.Identity(familyId, childId, deviceId)
                            )
                            startPolicyListener(context)
                            uploadNow(context)
                            onResult(true, "Paired! Ab ye phone parent se connected hai.")
                        }
                        .addOnFailureListener { e ->
                            onResult(false, "Pairing failed: ${e.message}")
                        }
                }
                .addOnFailureListener { e ->
                    onResult(false, e.message ?: "Code wrong ya expire ho gaya.")
                }
        }

        if (auth.currentUser == null) {
            auth.signInAnonymously()
                .addOnSuccessListener { signIn() }
                .addOnFailureListener { e ->
                    onResult(false, "Sign-in failed: ${e.message}")
                }
        } else {
            signIn()
        }
    }

    /** Listen for policy changes and persist them for offline enforcement. */
    fun startPolicyListener(context: Context) {
        val identity = DeviceIdentity.load(context) ?: return
        if (!isConfigured(context)) return
        policyListener?.remove()
        policyListener = FirebaseFirestore.getInstance()
            .document("policies/${identity.childId}")
            .addSnapshotListener { snapshot, error ->
                if (error != null) {
                    Log.w(TAG, "Policy listener error: ${error.message}")
                    return@addSnapshotListener
                }
                val data = snapshot?.data ?: return@addSnapshotListener
                PolicyStore.save(context, policyMapToJson(data))
                Log.i(TAG, "Policy v${data["version"]} saved locally")
            }
    }

    /** One-shot policy fetch, used when an FCM policy_refresh wake arrives. */
    fun refreshPolicy(context: Context) {
        val identity = DeviceIdentity.load(context) ?: return
        if (!isConfigured(context)) return
        FirebaseFirestore.getInstance()
            .document("policies/${identity.childId}")
            .get()
            .addOnSuccessListener { snapshot ->
                snapshot.data?.let { PolicyStore.save(context, policyMapToJson(it)) }
            }
            .addOnFailureListener { e ->
                Log.w(TAG, "Policy refresh failed: ${e.message}")
            }
    }

    /**
     * Upload today's usage + device heartbeat. Called on service start,
     * every 15 minutes by SyncWorker, and after pairing.
     */
    fun uploadNow(context: Context) {
        val identity = DeviceIdentity.load(context) ?: return
        if (!isConfigured(context)) return
        if (FirebaseAuth.getInstance().currentUser == null) {
            Log.w(TAG, "Not signed in; skipping upload")
            return
        }

        val usage = UsageTracker.usageMinutesToday(context)
        val dateKey = SimpleDateFormat("yyyy-MM-dd", Locale.US).format(Date())
        val db = FirebaseFirestore.getInstance()

        db.document("usageDaily/${identity.childId}_$dateKey")
            .set(
                mapOf(
                    "familyId" to identity.familyId,
                    "childId" to identity.childId,
                    "date" to dateKey,
                    "totalMinutes" to usage.values.sum(),
                    "apps" to usage,
                    "updatedAt" to FieldValue.serverTimestamp()
                )
            )
            .addOnFailureListener { e ->
                Log.w(TAG, "Usage upload failed: ${e.message}")
            }

        val heartbeat = mutableMapOf<String, Any?>(
            "batteryPercent" to batteryPercent(context),
            "permissionHealth" to PermissionHealth.check(context).toMap(),
            "appVersion" to appVersion(context),
            "model" to "${Build.MANUFACTURER} ${Build.MODEL}",
            "androidVersion" to Build.VERSION.RELEASE,
            "lastSeenAt" to FieldValue.serverTimestamp()
        )
        FirebaseMessaging.getInstance().token
            .addOnSuccessListener { token ->
                heartbeat["fcmToken"] = token
                writeHeartbeat(db, identity.deviceId, heartbeat)
            }
            .addOnFailureListener {
                writeHeartbeat(db, identity.deviceId, heartbeat)
            }
    }

    /** Save a rotated FCM token so policy wakes keep reaching this phone. */
    fun updateFcmToken(context: Context, token: String) {
        val identity = DeviceIdentity.load(context) ?: return
        if (!isConfigured(context)) return
        writeHeartbeat(
            FirebaseFirestore.getInstance(),
            identity.deviceId,
            mapOf(
                "fcmToken" to token,
                "lastSeenAt" to FieldValue.serverTimestamp()
            )
        )
    }

    private fun writeHeartbeat(
        db: FirebaseFirestore,
        deviceId: String,
        fields: Map<String, Any?>
    ) {
        db.document("devices/$deviceId")
            .update(fields)
            .addOnFailureListener { e ->
                Log.w(TAG, "Heartbeat failed: ${e.message}")
            }
    }

    /** Convert the Firestore policy map into PolicyStore's JSON format. */
    private fun policyMapToJson(data: Map<String, Any?>): String {
        val obj = JSONObject()
        obj.put("version", (data["version"] as? Number)?.toLong() ?: 0L)
        obj.put("instantBlock", data["instantBlock"] as? Boolean ?: false)

        val limits = JSONObject()
        (data["appLimitsMinutes"] as? Map<*, *>)?.forEach { (pkg, minutes) ->
            limits.put(pkg.toString(), (minutes as? Number)?.toInt() ?: 0)
        }
        obj.put("appLimitsMinutes", limits)

        fun stringArray(key: String): JSONArray {
            val array = JSONArray()
            (data[key] as? List<*>)?.forEach { array.put(it.toString()) }
            return array
        }
        obj.put("blockedApps", stringArray("blockedApps"))
        obj.put("alwaysAllowedApps", stringArray("alwaysAllowedApps"))

        val downtime = JSONArray()
        (data["downtime"] as? List<*>)?.forEach { entry ->
            val window = entry as? Map<*, *> ?: return@forEach
            val days = JSONArray()
            (window["daysOfWeek"] as? List<*>)?.forEach {
                days.put((it as? Number)?.toInt() ?: 0)
            }
            downtime.put(
                JSONObject()
                    .put("name", window["name"]?.toString() ?: "Downtime")
                    .put("daysOfWeek", days)
                    .put(
                        "startMinuteOfDay",
                        (window["startMinuteOfDay"] as? Number)?.toInt() ?: 0
                    )
                    .put(
                        "endMinuteOfDay",
                        (window["endMinuteOfDay"] as? Number)?.toInt() ?: 0
                    )
            )
        }
        obj.put("downtime", downtime)
        return obj.toString()
    }

    private fun batteryPercent(context: Context): Int? {
        val intent = context.registerReceiver(
            null, IntentFilter(Intent.ACTION_BATTERY_CHANGED)
        ) ?: return null
        val level = intent.getIntExtra(BatteryManager.EXTRA_LEVEL, -1)
        val scale = intent.getIntExtra(BatteryManager.EXTRA_SCALE, -1)
        if (level < 0 || scale <= 0) return null
        return level * 100 / scale
    }

    private fun appVersion(context: Context): String {
        return try {
            context.packageManager
                .getPackageInfo(context.packageName, 0)
                .versionName ?: ""
        } catch (e: Exception) {
            ""
        }
    }
}
