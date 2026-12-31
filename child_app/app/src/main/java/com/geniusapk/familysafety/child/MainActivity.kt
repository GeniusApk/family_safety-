package com.geniusapk.familysafety.child

import android.Manifest
import android.app.Activity
import android.app.AlertDialog
import android.content.pm.PackageManager
import android.content.Intent
import android.net.Uri
import android.os.Bundle
import android.provider.Settings
import android.text.InputType
import android.view.Gravity
import android.widget.Button
import android.widget.EditText
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.TextView
import androidx.core.content.ContextCompat

/**
 * Child home + permission wizard + pairing entry.
 * Disclosure is shown before any permission is requested, and the app
 * always stays visible with a persistent notification.
 */
class MainActivity : Activity() {

    private var pairingStatus: String? = null
    private var showDisclosure = false
    private var showGuide = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        // Protection (and its persistent notification) starts only after
        // the prominent disclosure has been accepted.
        if (ConsentStore.hasConsented(this)) {
            ContextCompat.startForegroundService(
                this,
                Intent(this, ProtectionService::class.java)
            )
        }
        render()
    }

    override fun onResume() {
        super.onResume()
        render()
    }

    private fun render() {
        if (!ConsentStore.hasConsented(this) || showDisclosure) {
            renderDisclosure()
            return
        }
        if (showGuide) {
            renderGuide()
            return
        }
        val health = PermissionHealth.check(this)
        val paired = DeviceIdentity.isPaired(this)
        val firebaseReady = FirebaseSync.isConfigured(this)

        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(56, 56, 56, 56)
        }

        fun addText(text: String, size: Float = 16f, bold: Boolean = false) {
            layout.addView(TextView(this).apply {
                this.text = text
                textSize = size
                if (bold) setTypeface(typeface, android.graphics.Typeface.BOLD)
                setPadding(0, 12, 0, 12)
            })
        }

        fun addButton(label: String, action: () -> Unit) {
            layout.addView(Button(this).apply {
                text = label
                setOnClickListener { action() }
            })
        }

        addText("Family Safety", 26f, bold = true)
        addText(
            "Ye app tumhare parents ke set kiye hue app limits, study time " +
                "aur location sharing ko chalata hai. Ye app hamesha visible " +
                "rahega aur notification dikhayega.\n\n" +
                "This app applies parent-set app limits, study time and " +
                "location sharing. It always stays visible with a notification."
        )

        if (!health.allOk) {
            addText(
                "⚠ Kuch setup baki hai — neeche wale steps poore karo, " +
                    "warna limits/location sahi kaam nahi karenge.\n" +
                    "Some setup is incomplete — finish the steps below or " +
                    "limits/location will not work properly.",
                16f, bold = true
            )
        }
        addButton("Parent kya dekh sakta hai / What parents can see") {
            showDisclosure = true
            render()
        }
        addButton("Setup checklist + phone guide / ${OemGuide.currentGuide().brand}") {
            showGuide = true
            render()
        }

        addText("Pairing / Parent se connect", 20f, bold = true)
        when {
            paired -> {
                addText("Connected hai / This phone is paired with your parent.")
                addButton("Sync now") {
                    FirebaseSync.uploadNow(this)
                    FirebaseSync.refreshPolicy(this)
                    pairingStatus = "Sync started…"
                    render()
                }
            }
            !firebaseReady -> {
                addText(
                    "Firebase setup baki hai. Parent ko docs/FIREBASE_SETUP.md " +
                        "follow karke setup complete karna hoga.\n" +
                        "Firebase is not configured in this build yet."
                )
            }
            else -> {
                addText(
                    "Parent ke phone se 6-digit code lo aur yahan daalo.\n" +
                        "Enter the 6-digit code from your parent's phone."
                )
                val codeInput = EditText(this).apply {
                    hint = "6-digit code"
                    inputType = InputType.TYPE_CLASS_NUMBER
                    setPadding(24, 24, 24, 24)
                }
                layout.addView(codeInput)
                addButton("Pair this phone") {
                    val code = codeInput.text.toString().trim()
                    if (code.length != 6) {
                        pairingStatus = "6-digit code daalo."
                        render()
                        return@addButton
                    }
                    pairingStatus = "Pairing…"
                    render()
                    FirebaseSync.pairWithCode(this, code) { success, message ->
                        runOnUiThread {
                            pairingStatus = message
                            if (success) {
                                SyncWorker.schedule(this)
                            }
                            render()
                        }
                    }
                }
            }
        }
        pairingStatus?.let { addText(it) }

        addText("Setup status", 20f, bold = true)
        addText("Usage access: ${status(health.usageAccess)}")
        addText("Accessibility (app detection): ${status(health.accessibility)}")
        addText("Display over other apps: ${status(health.overlay)}")
        addText("Location: ${status(health.location)}")
        addText("Background location (ghar/school alerts): ${status(health.backgroundLocation)}")
        addText("Notifications: ${status(health.notifications)}")
        addText("Battery exemption: ${status(health.batteryExemption)}")
        addText(
            "Location sharing ON hai jab phone paired hai — parent tumhari " +
                "location aur ghar/school aane-jaane ke alerts dekh sakta hai.\n" +
                "Location sharing is ON while paired: your parent can see " +
                "your location and home/school arrival alerts."
        )

        if (!health.usageAccess) {
            addButton("1. Allow Usage Access") {
                startActivity(Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS))
            }
        }
        if (!health.overlay) {
            addButton("2. Allow Display Over Other Apps") {
                startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                        Uri.parse("package:$packageName")
                    )
                )
            }
        }
        if (!health.accessibility) {
            addButton("3. Enable Accessibility (app detection)") {
                startActivity(Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS))
            }
        }
        if (!health.batteryExemption) {
            addButton("4. Allow Background Running") {
                startActivity(
                    Intent(
                        Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                        Uri.parse("package:$packageName")
                    )
                )
            }
        }
        if (!health.location) {
            addButton("5. Allow Location") {
                requestPermissions(
                    arrayOf(
                        Manifest.permission.ACCESS_FINE_LOCATION,
                        Manifest.permission.ACCESS_COARSE_LOCATION
                    ),
                    1001
                )
            }
        } else if (!health.backgroundLocation) {
            addButton("5. Allow Background Location (Allow all the time)") {
                // Android requires a separate settings step for background
                // location; the system screen explains it to the child.
                startActivity(
                    Intent(
                        Settings.ACTION_APPLICATION_DETAILS_SETTINGS,
                        Uri.parse("package:$packageName")
                    )
                )
            }
        }
        if (!health.notifications &&
            android.os.Build.VERSION.SDK_INT >= 33
        ) {
            addButton("6. Allow Notifications") {
                requestPermissions(
                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                    1002
                )
            }
        }
        addButton("SOS — Madad chahiye / I need help") {
            AlertDialog.Builder(this)
                .setTitle("SOS bhejein? / Send SOS?")
                .setMessage(
                    "Tumhari location aur battery parent ko bheji jayegi.\n" +
                        "Your location and battery will be sent to your parent."
                )
                .setPositiveButton("SOS bhejo / Send") { _, _ ->
                    pairingStatus = "SOS bhej rahe hain… / Sending SOS…"
                    render()
                    FirebaseSync.sendSos(this) { _, message ->
                        runOnUiThread {
                            pairingStatus = message
                            render()
                        }
                    }
                }
                .setNegativeButton("Cancel", null)
                .show()
        }

        val scroll = ScrollView(this).apply { addView(layout) }
        scroll.layoutParams = LinearLayout.LayoutParams(
            LinearLayout.LayoutParams.MATCH_PARENT,
            LinearLayout.LayoutParams.MATCH_PARENT
        )
        layout.gravity = Gravity.TOP
        setContentView(scroll)
    }


    /** Prominent disclosure; also re-viewable after consent. */
    private fun renderDisclosure() {
        val alreadyConsented = ConsentStore.hasConsented(this)
        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(56, 56, 56, 56)
        }
        fun addText(text: String, size: Float = 16f, bold: Boolean = false) {
            layout.addView(TextView(this).apply {
                this.text = text
                textSize = size
                if (bold) setTypeface(typeface, android.graphics.Typeface.BOLD)
                setPadding(0, 12, 0, 12)
            })
        }
        addText(DisclosureText.TITLE, 24f, bold = true)
        addText(DisclosureText.INTRO)
        addText(DisclosureText.PARENT_CAN_SEE_TITLE, 19f, bold = true)
        addText(DisclosureText.PARENT_CAN_SEE)
        addText(DisclosureText.NEVER_TITLE, 19f, bold = true)
        addText(DisclosureText.NEVER)
        addText(DisclosureText.STOP_TITLE, 19f, bold = true)
        addText(DisclosureText.STOP)
        layout.addView(Button(this).apply {
            text = if (alreadyConsented) {
                DisclosureText.BACK_BUTTON
            } else {
                DisclosureText.CONSENT_BUTTON
            }
            setOnClickListener {
                if (!alreadyConsented) {
                    ConsentStore.recordConsent(this@MainActivity)
                    ContextCompat.startForegroundService(
                        this@MainActivity,
                        Intent(this@MainActivity, ProtectionService::class.java)
                    )
                }
                showDisclosure = false
                render()
            }
        })
        val scroll = ScrollView(this).apply { addView(layout) }
        setContentView(scroll)
    }

    /** Setup checklist with live ticks + brand-specific OEM steps. */
    private fun renderGuide() {
        val health = PermissionHealth.check(this)
        val guide = OemGuide.currentGuide()
        val layout = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(56, 56, 56, 56)
        }
        fun addText(text: String, size: Float = 16f, bold: Boolean = false) {
            layout.addView(TextView(this).apply {
                this.text = text
                textSize = size
                if (bold) setTypeface(typeface, android.graphics.Typeface.BOLD)
                setPadding(0, 12, 0, 12)
            })
        }
        fun addButton(label: String, action: () -> Unit) {
            layout.addView(Button(this).apply {
                text = label
                setOnClickListener { action() }
            })
        }
        fun tick(ok: Boolean) = if (ok) "✓" else "✗"

        addText("Setup checklist", 24f, bold = true)
        addText("${tick(health.usageAccess)} Usage access")
        addText("${tick(health.accessibility)} Accessibility (app detection)")
        addText("${tick(health.overlay)} Display over other apps")
        addText("${tick(health.location)} Location")
        addText("${tick(health.backgroundLocation)} Background location (Allow all the time)")
        addText("${tick(health.notifications)} Notifications")
        addText("${tick(health.batteryExemption)} Battery exemption")
        addText(
            "Phone guide: ${guide.brand}\n" +
                "Kuch phones background apps band kar dete hain, isliye " +
                "ye steps zaroori hain. / Some phones kill background " +
                "apps, so these steps are important.",
            19f, bold = true
        )
        guide.steps.forEachIndexed { index, step ->
            addText("${index + 1}. $step")
        }
        addButton("Autostart settings kholo / Open autostart settings") {
            OemGuide.openAutostart(this)
        }
        addButton("Battery settings kholo / Open battery settings") {
            OemGuide.openBatterySettings(this)
        }
        addButton("App settings kholo / Open app settings") {
            OemGuide.openAppSettings(this)
        }
        addButton(DisclosureText.BACK_BUTTON) {
            showGuide = false
            render()
        }
        val scroll = ScrollView(this).apply { addView(layout) }
        setContentView(scroll)
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (grantResults.any { it == PackageManager.PERMISSION_GRANTED }) {
            LocationSync.start(this)
            GeofenceManager.start(this)
            FirebaseSync.uploadNow(this)
        }
        render()
    }

    private fun status(ok: Boolean): String = if (ok) "ON" else "OFF — setup needed"
}
