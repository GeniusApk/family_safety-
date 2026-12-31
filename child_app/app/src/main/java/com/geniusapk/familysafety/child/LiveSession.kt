package com.geniusapk.familysafety.child

/**
 * Phase 5 live check-in session model.
 *
 * Transparent by design: the child sees an incoming check-in banner,
 * camera/mic indicators stay visible, sessions time out, and every
 * session is written to an audit log. No hidden activation.
 */
data class LiveSession(
    val sessionId: String,
    val familyId: String,
    val childId: String,
    val status: Status,
    val createdAtMillis: Long,
    val expiresAtMillis: Long
) {
    enum class Status { REQUESTED, ACCEPTED, DECLINED, ACTIVE, ENDED, EXPIRED }
}
