package com.geniusapk.familysafety.child

import com.google.firebase.messaging.FirebaseMessagingService
import com.google.firebase.messaging.RemoteMessage

/**
 * Receives silent data wakes from the backend.
 * type=policy_refresh: parent changed limits/downtime/instant block —
 * download the new policy now (the Firestore listener also syncs it).
 * type=location_refresh: parent tapped "refresh location" — upload one
 * fresh fix now. Location sharing is disclosed to the child in the UI
 * and the persistent notification.
 * No notification is shown for these; the persistent ProtectionService
 * notification already tells the child protection is running.
 */
class FcmService : FirebaseMessagingService() {

    override fun onMessageReceived(message: RemoteMessage) {
        when (message.data["type"]) {
            "policy_refresh" -> {
                FirebaseSync.refreshPolicy(this)
                FirebaseSync.uploadNow(this)
            }
            "location_refresh" -> {
                LocationSync.requestSingleUpdate(this)
                FirebaseSync.uploadNow(this)
            }
        }
    }

    override fun onNewToken(token: String) {
        FirebaseSync.updateFcmToken(this, token)
    }
}
