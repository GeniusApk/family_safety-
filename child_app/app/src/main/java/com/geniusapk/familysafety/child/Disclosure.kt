package com.geniusapk.familysafety.child

import android.content.Context

/**
 * Prominent disclosure + consent (Google Play monitoring-app policy).
 * Shown on first launch BEFORE any permission request or pairing.
 * Consent is stored locally with a timestamp; the disclosure stays
 * re-viewable from the main screen ("What parents can see").
 */
object ConsentStore {
    private const val PREFS = "disclosure"
    private const val KEY_CONSENTED_AT = "consented_at"
    const val DISCLOSURE_VERSION = 1

    fun hasConsented(context: Context): Boolean =
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .getLong(KEY_CONSENTED_AT, 0L) > 0L

    fun recordConsent(context: Context) {
        context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
            .edit()
            .putLong(KEY_CONSENTED_AT, System.currentTimeMillis())
            .putInt("disclosure_version", DISCLOSURE_VERSION)
            .apply()
    }
}

object DisclosureText {
    const val TITLE = "Pehle ye samajh lo / Please read this first"

    const val INTRO =
        "Ye Family Safety app hai. Tumhare parent/guardian ne ise tumhari " +
            "safety aur study time ke liye lagaya hai. Ye chhupa hua app " +
            "nahi hai — icon hamesha dikhega aur notification bhi.\n\n" +
            "This is the Family Safety app, set up by your parent/guardian " +
            "for your safety and study time. It is NOT hidden — the icon " +
            "and a notification always stay visible."

    const val PARENT_CAN_SEE_TITLE = "Parent kya dekh sakta hai / What your parent can see"
    const val PARENT_CAN_SEE =
        "• Kaun si app kitni der use hui (screen time)\n" +
            "• App limits, study/downtime aur block — parent set karta hai\n" +
            "• Tumhari location aur ghar/school aane-jaane ke alerts\n" +
            "• Battery level aur naya app install/remove hone ka alert\n" +
            "• Koi zaroori permission band ho to uska alert\n" +
            "• SOS dabane par tumhari location\n\n" +
            "• Which apps you use and for how long (screen time)\n" +
            "• App limits, study/downtime and blocking set by your parent\n" +
            "• Your location and home/school arrival alerts\n" +
            "• Battery level and new-app install/remove alerts\n" +
            "• An alert if an important permission is turned off\n" +
            "• Your location when you press SOS"

    const val NEVER_TITLE = "Kya KABHI nahi dekha jata / What is NEVER collected"
    const val NEVER =
        "• Messages, WhatsApp/chat, calls — kabhi nahi\n" +
            "• Photos, camera, microphone — kabhi nahi\n" +
            "• Passwords, OTP, banking apps — kabhi nahi\n" +
            "• Notification ka content — kabhi nahi\n\n" +
            "• Messages, chats, calls — never\n" +
            "• Photos, camera, microphone — never\n" +
            "• Passwords, OTPs, banking apps — never\n" +
            "• Notification content — never"

    const val STOP_TITLE = "Band kaise karein / How to stop"
    const val STOP =
        "Parent se baat karke app uninstall kiya ja sakta hai — ye app " +
            "khud ko chhupata nahi aur uninstall rokta nahi. Koi sawal ho " +
            "to parent se poochho.\n\n" +
            "Talk to your parent to uninstall this app — it does not hide " +
            "itself or block uninstalling. Ask your parent if you have " +
            "any questions."

    const val CONSENT_BUTTON = "Samajh gaya/gayi, aage badho / I understand, continue"
    const val BACK_BUTTON = "Wapas / Back"
}
