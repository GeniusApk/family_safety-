package com.geniusapk.familysafety.child

import android.accessibilityservice.AccessibilityService
import android.content.Intent
import android.view.accessibility.AccessibilityEvent

/**
 * Detects the foreground app from window-state changes only.
 * canRetrieveWindowContent is false: this service never reads screen
 * content, messages or chats. It only applies parent-set limits.
 */
class AppDetectionService : AccessibilityService() {

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event?.eventType != AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED) return
        val packageName = event.packageName?.toString() ?: return
        if (packageName == this.packageName) return

        val policy = PolicyStore.load(this)
        val usedMinutes = UsageTracker.usedMinutesToday(this, packageName)

        if (policy.shouldBlock(packageName, usedMinutes)) {
            val intent = Intent(this, BlockActivity::class.java).apply {
                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK or Intent.FLAG_ACTIVITY_CLEAR_TOP)
                putExtra(BlockActivity.EXTRA_PACKAGE_NAME, packageName)
            }
            startActivity(intent)
        }
    }

    override fun onInterrupt() {
        // Nothing to clean up; detection is event-driven.
    }
}
