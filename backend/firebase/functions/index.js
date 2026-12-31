const crypto = require("crypto");
const { onCall, HttpsError } = require("firebase-functions/v2/https");
const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();
const FieldValue = admin.firestore.FieldValue;

const PAIRING_CODE_TTL_MS = 10 * 60 * 1000; // 10 minutes
const MAX_CODES_PER_HOUR = 10; // per parent account
const MAX_REDEEM_ATTEMPTS_PER_HOUR = 20; // per IP address

// ---------------------------------------------------------------------------
// Helpers
// ---------------------------------------------------------------------------

function hashCode(code, salt) {
  return crypto.createHash("sha256").update(`${salt}:${code}`).digest("hex");
}

function safeEqualHex(a, b) {
  const bufA = Buffer.from(a, "hex");
  const bufB = Buffer.from(b, "hex");
  return bufA.length === bufB.length && crypto.timingSafeEqual(bufA, bufB);
}

async function requireFamilyOwner(uid, familyId) {
  const familySnap = await db.doc(`families/${familyId}`).get();
  if (!familySnap.exists || familySnap.data().ownerUid !== uid) {
    throw new HttpsError("permission-denied", "You do not own this family.");
  }
  return familySnap;
}

function cleanStringList(value, field, maxItems = 200) {
  if (value === undefined) return undefined;
  if (!Array.isArray(value) || value.length > maxItems) {
    throw new HttpsError("invalid-argument", `${field} must be a list.`);
  }
  return value.map((item) => {
    if (typeof item !== "string" || item.length === 0 || item.length > 200) {
      throw new HttpsError("invalid-argument", `${field} has an invalid entry.`);
    }
    return item;
  });
}

// ---------------------------------------------------------------------------
// Pairing: parent creates a 6-digit code
// ---------------------------------------------------------------------------

/**
 * Callable: createPairingCode({ familyId, childId })
 * Only the family owner can call this. The plain code is returned once to the
 * parent; Firestore stores only a salted hash. Pairing codes are never
 * readable by clients (see firestore.rules).
 */
exports.createPairingCode = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Parent must be signed in.");
  }
  const { familyId, childId } = request.data || {};
  if (!familyId || !childId) {
    throw new HttpsError("invalid-argument", "familyId and childId are required.");
  }
  await requireFamilyOwner(request.auth.uid, familyId);

  const childSnap = await db.doc(`families/${familyId}/children/${childId}`).get();
  if (!childSnap.exists) {
    throw new HttpsError("not-found", "Child profile not found.");
  }

  // Rate limit: max codes per parent per hour.
  const hourAgo = admin.firestore.Timestamp.fromMillis(Date.now() - 60 * 60 * 1000);
  const recent = await db
    .collection("pairingCodes")
    .where("createdBy", "==", request.auth.uid)
    .where("createdAt", ">", hourAgo)
    .get();
  if (recent.size >= MAX_CODES_PER_HOUR) {
    throw new HttpsError(
      "resource-exhausted",
      "Too many pairing codes created. Try again in an hour."
    );
  }

  // Invalidate any still-unused codes for this child so only one is live.
  const stale = await db
    .collection("pairingCodes")
    .where("childId", "==", childId)
    .where("used", "==", false)
    .get();
  const batch = db.batch();
  stale.docs.forEach((doc) => batch.update(doc.ref, { used: true, invalidated: true }));

  const code = String(crypto.randomInt(0, 1000000)).padStart(6, "0");
  const salt = crypto.randomBytes(16).toString("hex");
  const expiresAt = admin.firestore.Timestamp.fromMillis(Date.now() + PAIRING_CODE_TTL_MS);

  const codeRef = db.collection("pairingCodes").doc();
  batch.set(codeRef, {
    familyId,
    childId,
    codeHash: hashCode(code, salt),
    salt,
    createdBy: request.auth.uid,
    createdAt: FieldValue.serverTimestamp(),
    expiresAt,
    used: false,
  });
  await batch.commit();

  return { code, expiresAt: expiresAt.toMillis() };
});

// ---------------------------------------------------------------------------
// Pairing: child device redeems the code
// ---------------------------------------------------------------------------

/**
 * Callable: redeemPairingCode({ code, device: { model, androidVersion, appVersion } })
 * The child app signs in anonymously first, then calls this. On success the
 * device is bound to the family/child and receives a custom token whose
 * claims (familyId, childId, deviceId, role=child) drive firestore.rules.
 */
exports.redeemPairingCode = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Sign in anonymously before pairing.");
  }
  const { code, device } = request.data || {};
  if (typeof code !== "string" || !/^\d{6}$/.test(code)) {
    throw new HttpsError("invalid-argument", "Enter the 6-digit pairing code.");
  }

  // Rate limit redemption attempts per IP to slow down code guessing.
  const ip = request.rawRequest?.ip || "unknown";
  const ipHash = crypto.createHash("sha256").update(ip).digest("hex");
  const attemptRef = db.doc(`pairingAttempts/${ipHash}`);
  const hourAgoMs = Date.now() - 60 * 60 * 1000;
  const attemptSnap = await attemptRef.get();
  const attempts = (attemptSnap.data()?.attempts || []).filter((t) => t > hourAgoMs);
  if (attempts.length >= MAX_REDEEM_ATTEMPTS_PER_HOUR) {
    throw new HttpsError(
      "resource-exhausted",
      "Too many pairing attempts. Try again in an hour."
    );
  }
  attempts.push(Date.now());
  await attemptRef.set({ attempts, updatedAt: FieldValue.serverTimestamp() });

  // Find a live code whose salted hash matches. Pilot scale: the number of
  // simultaneously active codes is small. TODO before scale: store an
  // HMAC lookup key with a server secret and query by it directly.
  const now = admin.firestore.Timestamp.now();
  const active = await db
    .collection("pairingCodes")
    .where("used", "==", false)
    .where("expiresAt", ">", now)
    .limit(200)
    .get();
  const match = active.docs.find((doc) =>
    safeEqualHex(hashCode(code, doc.data().salt), doc.data().codeHash)
  );
  if (!match) {
    throw new HttpsError("not-found", "Code is wrong or expired. Ask your parent for a new code.");
  }

  const { familyId, childId } = match.data();
  const deviceId = crypto.randomUUID();
  const deviceUid = `device_${deviceId}`;

  await db.runTransaction(async (tx) => {
    const codeSnap = await tx.get(match.ref);
    if (!codeSnap.exists || codeSnap.data().used) {
      throw new HttpsError("failed-precondition", "Code was already used.");
    }
    const childRef = db.doc(`families/${familyId}/children/${childId}`);
    const childSnap = await tx.get(childRef);
    if (!childSnap.exists) {
      throw new HttpsError("not-found", "Child profile no longer exists.");
    }

    tx.update(match.ref, {
      used: true,
      usedAt: FieldValue.serverTimestamp(),
      usedByDeviceId: deviceId,
    });
    tx.set(db.doc(`devices/${deviceId}`), {
      familyId,
      childId,
      model: String(device?.model || "Android phone").slice(0, 100),
      androidVersion: String(device?.androidVersion || "").slice(0, 50),
      appVersion: String(device?.appVersion || "").slice(0, 50),
      batteryPercent: null,
      permissionHealth: {},
      fcmToken: null,
      pairedAt: FieldValue.serverTimestamp(),
      lastSeenAt: FieldValue.serverTimestamp(),
    });
    tx.update(childRef, { pairedDeviceId: deviceId });

    // Create a default policy if this child does not have one yet.
    const policyRef = db.doc(`policies/${childId}`);
    const policySnap = await tx.get(policyRef);
    if (!policySnap.exists) {
      tx.set(policyRef, {
        familyId,
        childId,
        version: 1,
        appLimitsMinutes: {},
        blockedApps: [],
        alwaysAllowedApps: [
          "com.geniusapk.familysafety.child",
          "com.android.dialer",
          "com.google.android.dialer",
        ],
        downtime: [],
        instantBlock: false,
        updatedAt: FieldValue.serverTimestamp(),
      });
    }
  });

  const customToken = await admin.auth().createCustomToken(deviceUid, {
    role: "child",
    familyId,
    childId,
    deviceId,
  });

  return { customToken, familyId, childId, deviceId };
});

// ---------------------------------------------------------------------------
// Policy writes (validated, version-incremented, wakes the child device)
// ---------------------------------------------------------------------------

/**
 * Callable: setPolicy({ familyId, childId, appLimitsMinutes, blockedApps,
 *                       alwaysAllowedApps, downtime, instantBlock })
 * Only fields provided are changed. Version increments on every write so the
 * child app can tell it has the latest policy.
 */
exports.setPolicy = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Parent must be signed in.");
  }
  const data = request.data || {};
  const { familyId, childId } = data;
  if (!familyId || !childId) {
    throw new HttpsError("invalid-argument", "familyId and childId are required.");
  }
  await requireFamilyOwner(request.auth.uid, familyId);

  const updates = {};

  if (data.appLimitsMinutes !== undefined) {
    if (typeof data.appLimitsMinutes !== "object" || data.appLimitsMinutes === null) {
      throw new HttpsError("invalid-argument", "appLimitsMinutes must be a map.");
    }
    const limits = {};
    for (const [pkg, minutes] of Object.entries(data.appLimitsMinutes)) {
      if (pkg.length > 200 || !Number.isInteger(minutes) || minutes < 0 || minutes > 1440) {
        throw new HttpsError(
          "invalid-argument",
          `Limit for ${pkg} must be whole minutes between 0 and 1440.`
        );
      }
      limits[pkg] = minutes;
    }
    updates.appLimitsMinutes = limits;
  }

  const blockedApps = cleanStringList(data.blockedApps, "blockedApps");
  if (blockedApps !== undefined) updates.blockedApps = blockedApps;
  const alwaysAllowedApps = cleanStringList(data.alwaysAllowedApps, "alwaysAllowedApps");
  if (alwaysAllowedApps !== undefined) {
    // The child app itself and the dialer must always stay usable.
    for (const required of [
      "com.geniusapk.familysafety.child",
      "com.android.dialer",
      "com.google.android.dialer",
    ]) {
      if (!alwaysAllowedApps.includes(required)) alwaysAllowedApps.push(required);
    }
    updates.alwaysAllowedApps = alwaysAllowedApps;
  }

  if (data.downtime !== undefined) {
    if (!Array.isArray(data.downtime) || data.downtime.length > 20) {
      throw new HttpsError("invalid-argument", "downtime must be a list of at most 20 windows.");
    }
    updates.downtime = data.downtime.map((window) => {
      const valid =
        window &&
        typeof window.name === "string" &&
        window.name.length <= 60 &&
        Array.isArray(window.daysOfWeek) &&
        window.daysOfWeek.every((d) => Number.isInteger(d) && d >= 1 && d <= 7) &&
        Number.isInteger(window.startMinuteOfDay) &&
        window.startMinuteOfDay >= 0 &&
        window.startMinuteOfDay < 1440 &&
        Number.isInteger(window.endMinuteOfDay) &&
        window.endMinuteOfDay >= 0 &&
        window.endMinuteOfDay < 1440;
      if (!valid) {
        throw new HttpsError("invalid-argument", "A downtime window is invalid.");
      }
      return {
        name: window.name,
        daysOfWeek: window.daysOfWeek,
        startMinuteOfDay: window.startMinuteOfDay,
        endMinuteOfDay: window.endMinuteOfDay,
      };
    });
  }

  if (data.instantBlock !== undefined) {
    if (typeof data.instantBlock !== "boolean") {
      throw new HttpsError("invalid-argument", "instantBlock must be true or false.");
    }
    updates.instantBlock = data.instantBlock;
  }

  if (Object.keys(updates).length === 0) {
    throw new HttpsError("invalid-argument", "Nothing to update.");
  }

  const policyRef = db.doc(`policies/${childId}`);
  const newVersion = await db.runTransaction(async (tx) => {
    const snap = await tx.get(policyRef);
    const current = snap.exists ? snap.data() : {};
    if (snap.exists && current.familyId !== familyId) {
      throw new HttpsError("permission-denied", "Policy belongs to another family.");
    }
    const version = (current.version || 0) + 1;
    tx.set(
      policyRef,
      {
        familyId,
        childId,
        appLimitsMinutes: {},
        blockedApps: [],
        alwaysAllowedApps: [],
        downtime: [],
        instantBlock: false,
        ...current,
        ...updates,
        version,
        updatedAt: FieldValue.serverTimestamp(),
      },
      { merge: true }
    );
    return version;
  });

  // Wake the child device so it downloads the new policy immediately.
  // The child also has a Firestore listener, so this is best-effort.
  try {
    const childSnap = await db.doc(`families/${familyId}/children/${childId}`).get();
    const deviceId = childSnap.data()?.pairedDeviceId;
    if (deviceId) {
      const deviceSnap = await db.doc(`devices/${deviceId}`).get();
      const fcmToken = deviceSnap.data()?.fcmToken;
      if (fcmToken) {
        await admin.messaging().send({
          token: fcmToken,
          data: { type: "policy_refresh", childId, version: String(newVersion) },
          android: { priority: "high" },
        });
      }
    }
  } catch (error) {
    console.warn("Policy FCM wake failed (listener will still sync):", error.message);
  }

  return { version: newVersion };
});

// ---------------------------------------------------------------------------
// Scheduled cleanup
// ---------------------------------------------------------------------------

/**
 * Delete location points older than 30 days.
 * Runs daily; keeps route history privacy-friendly.
 */
exports.cleanupOldLocations = onSchedule("every 24 hours", async () => {
  const cutoff = admin.firestore.Timestamp.fromMillis(
    Date.now() - 30 * 24 * 60 * 60 * 1000
  );
  let deleted = 0;
  // Loop in batches so a backlog bigger than 500 still clears.
  for (;;) {
    const snapshot = await db
      .collectionGroup("points")
      .where("recordedAt", "<", cutoff)
      .limit(500)
      .get();
    if (snapshot.empty) break;
    const batch = db.batch();
    snapshot.docs.forEach((doc) => batch.delete(doc.ref));
    await batch.commit();
    deleted += snapshot.size;
    if (snapshot.size < 500) break;
  }
  console.log(`Deleted ${deleted} old location points`);
});

/** Delete expired pairing codes and stale pairing-attempt records daily. */
exports.cleanupPairingData = onSchedule("every 24 hours", async () => {
  const now = admin.firestore.Timestamp.now();
  const expired = await db
    .collection("pairingCodes")
    .where("expiresAt", "<", now)
    .limit(500)
    .get();
  const batch = db.batch();
  expired.docs.forEach((doc) => batch.delete(doc.ref));
  await batch.commit();
  console.log(`Deleted ${expired.size} expired pairing codes`);
});

// ---------------------------------------------------------------------------
// Alert notifications
// ---------------------------------------------------------------------------

/**
 * Send an FCM push to the parent when a new alert is created.
 * Parent FCM tokens are stored on families/{familyId}.parentFcmTokens.
 */
exports.notifyParentOnAlert = onDocumentCreated(
  "alerts/{familyId}/items/{alertId}",
  async (event) => {
    const alert = event.data.data();
    const familyId = event.params.familyId;
    const familySnap = await db.doc(`families/${familyId}`).get();
    const tokens = familySnap.data()?.parentFcmTokens || [];
    if (tokens.length === 0) return;

    const titles = {
      sos: "SOS — madad chahiye / SOS — help needed",
      geofence_enter: "Ghar/school pahuncha / Arrived at a place",
      geofence_exit: "Ghar/school se nikla / Left a place",
      new_app: "Naya app install hua / New app installed",
      app_removed: "App hataya gaya / App removed",
      permission_off: "Permission band ho gayi / Permission turned off",
      low_battery: "Battery kam hai / Low battery",
      limit_reached: "App limit poori / App limit reached",
      info: "Family Safety alert",
    };
    const response = await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: titles[alert.type] || "Family Safety alert",
        body: alert.message || "New alert from your child's phone",
      },
      data: { type: alert.type || "info", childId: alert.childId || "" },
      android: {
        priority: alert.type === "sos" ? "high" : "normal",
        notification: {
          channelId: alert.type === "sos" ? "sos_alerts" : "family_alerts",
        },
      },
    });

    // Prune tokens FCM says are dead so the list does not grow forever.
    const deadTokens = tokens.filter((_, i) => {
      const error = response.responses[i]?.error;
      return (
        error?.code === "messaging/registration-token-not-registered" ||
        error?.code === "messaging/invalid-registration-token"
      );
    });
    if (deadTokens.length > 0) {
      await familySnap.ref.update({
        parentFcmTokens: FieldValue.arrayRemove(...deadTokens),
      });
    }
  }
);

// ---------------------------------------------------------------------------
// Phase 2: parent asks the child phone for a fresh location fix
// ---------------------------------------------------------------------------

/**
 * Callable: requestLocationRefresh({ familyId, childId })
 * Sends a silent FCM data wake (type=location_refresh); the child app
 * uploads one fresh point. Location sharing is disclosed on the child
 * phone (UI + persistent notification).
 */
exports.requestLocationRefresh = onCall(async (request) => {
  if (!request.auth) {
    throw new HttpsError("unauthenticated", "Parent must be signed in.");
  }
  const { familyId, childId } = request.data || {};
  if (!familyId || !childId) {
    throw new HttpsError("invalid-argument", "familyId and childId are required.");
  }
  await requireFamilyOwner(request.auth.uid, familyId);

  const childSnap = await db.doc(`families/${familyId}/children/${childId}`).get();
  const deviceId = childSnap.data()?.pairedDeviceId;
  if (!deviceId) {
    throw new HttpsError("failed-precondition", "Child phone is not paired yet.");
  }
  const deviceSnap = await db.doc(`devices/${deviceId}`).get();
  const fcmToken = deviceSnap.data()?.fcmToken;
  if (!fcmToken) {
    throw new HttpsError(
      "failed-precondition",
      "Child phone has not synced yet; location will update on its next sync."
    );
  }
  await admin.messaging().send({
    token: fcmToken,
    data: { type: "location_refresh", childId },
    android: { priority: "high" },
  });
  return { sent: true };
});

// ---------------------------------------------------------------------------
// Phase 2: weekly report (Monday 8am Asia/Kolkata)
// ---------------------------------------------------------------------------

function dateKey(date) {
  return date.toISOString().slice(0, 10);
}

/**
 * Aggregate the last 7 days of usageDaily per child into
 * weeklyReports/{childId}_{weekStartDate} and push a summary to the parent.
 * The parent app also computes the same view client-side as a fallback.
 */
exports.weeklyReport = onSchedule(
  { schedule: "0 8 * * 1", timeZone: "Asia/Kolkata" },
  async () => {
    const today = new Date();
    const days = [];
    for (let i = 7; i >= 1; i--) {
      const d = new Date(today.getTime() - i * 24 * 60 * 60 * 1000);
      days.push(dateKey(d));
    }
    const weekStart = days[0];
    const weekEnd = days[days.length - 1];

    const families = await db.collection("families").get();
    for (const family of families.docs) {
      const children = await family.ref.collection("children").get();
      for (const child of children.docs) {
        let totalMinutes = 0;
        let activeDays = 0;
        const appTotals = {};
        for (const day of days) {
          const snap = await db.doc(`usageDaily/${child.id}_${day}`).get();
          if (!snap.exists) continue;
          const data = snap.data();
          totalMinutes += data.totalMinutes || 0;
          if ((data.totalMinutes || 0) > 0) activeDays++;
          for (const [pkg, minutes] of Object.entries(data.apps || {})) {
            appTotals[pkg] = (appTotals[pkg] || 0) + (minutes || 0);
          }
        }
        const topApps = Object.entries(appTotals)
          .sort((a, b) => b[1] - a[1])
          .slice(0, 5)
          .map(([packageName, minutes]) => ({ packageName, minutes }));

        await db.doc(`weeklyReports/${child.id}_${weekStart}`).set({
          familyId: family.id,
          childId: child.id,
          childName: child.data().name || "Child",
          weekStart,
          weekEnd,
          totalMinutes,
          dailyAverageMinutes: Math.round(totalMinutes / 7),
          activeDays,
          topApps,
          createdAt: FieldValue.serverTimestamp(),
        });

        const tokens = family.data().parentFcmTokens || [];
        if (tokens.length > 0) {
          const hours = Math.floor(totalMinutes / 60);
          const mins = totalMinutes % 60;
          try {
            await admin.messaging().sendEachForMulticast({
              tokens,
              notification: {
                title: "Weekly report / Hafta report taiyaar hai",
                body:
                  `${child.data().name || "Child"}: ${hours}h ${mins}m screen time ` +
                  "is hafte. App me poori report dekhein.",
              },
              data: { type: "weekly_report", childId: child.id },
            });
          } catch (error) {
            console.warn("Weekly report push failed:", error.message);
          }
        }
      }
    }
    console.log(`Weekly reports written for ${weekStart}..${weekEnd}`);
  }
);
