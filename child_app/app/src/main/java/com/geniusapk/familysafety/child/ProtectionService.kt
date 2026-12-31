package com.geniusapk.familysafety.child

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Intent
import android.os.Build
import android.os.IBinder
import androidx.core.app.NotificationCompat

/**
 * Foreground service that keeps protection running and visible.
 * The persistent notification is a Play policy requirement for
 * monitoring apps and a trust feature for the child.
 *
 * Phase 2: also runs balanced-power location updates and geofence
 * registration; the notification text discloses location sharing.
 */
class ProtectionService : Service() {

    override fun onCreate() {
        super.onCreate()
        createNotificationChannel()
        startForeground(NOTIFICATION_ID, buildNotification())
        // Phase 1 sync: policy listener + periodic usage/heartbeat upload.
        // No-ops gracefully before pairing or Firebase setup.
        FirebaseSync.startPolicyListener(this)
        FirebaseSync.uploadNow(this)
        LocationSync.start(this)
        GeofenceManager.start(this)
        SyncWorker.schedule(this)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        // Refresh the persistent notification so it reflects setup health
        // (repair guidance instead of silent failure). No extra alerts:
        // permission-off push alerts are deduped in FirebaseSync.
        startForeground(NOTIFICATION_ID, buildNotification())
        FirebaseSync.uploadNow(this)
        LocationSync.start(this)
        return START_STICKY
    }

    override fun onDestroy() {
        LocationSync.stop(this)
        super.onDestroy()
    }

    override fun onBind(intent: Intent?): IBinder? = null

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Family Safety protection",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows while parent-set protection is running"
            }
            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(): Notification {
        val health = PermissionHealth.check(this)
        val tapIntent = PendingIntent.getActivity(
            this,
            0,
            Intent(this, MainActivity::class.java),
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val title: String
        val text: String
        if (health.allOk) {
            title = "Family Safety is on"
            text = "Parent-set limits and location sharing are active"
        } else {
            title = "Family Safety setup incomplete / Setup baki hai"
            text = "Tap to finish setup so limits and location keep working"
        }
        return NotificationCompat.Builder(this, CHANNEL_ID)
            .setContentTitle(title)
            .setContentText(text)
            .setSmallIcon(android.R.drawable.ic_lock_lock)
            .setContentIntent(tapIntent)
            .setOngoing(true)
            .build()
    }

    companion object {
        private const val CHANNEL_ID = "protection"
        private const val NOTIFICATION_ID = 1001
    }
}
