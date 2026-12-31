const { onSchedule } = require("firebase-functions/v2/scheduler");
const { onDocumentCreated } = require("firebase-functions/v2/firestore");
const admin = require("firebase-admin");

admin.initializeApp();
const db = admin.firestore();

/**
 * Delete location points older than 30 days.
 * Runs daily; keeps route history privacy-friendly.
 */
exports.cleanupOldLocations = onSchedule("every 24 hours", async () => {
  const cutoff = admin.firestore.Timestamp.fromMillis(
    Date.now() - 30 * 24 * 60 * 60 * 1000
  );
  const snapshot = await db
    .collectionGroup("points")
    .where("recordedAt", "<", cutoff)
    .limit(500)
    .get();

  const batch = db.batch();
  snapshot.docs.forEach((doc) => batch.delete(doc.ref));
  await batch.commit();
  console.log(`Deleted ${snapshot.size} old location points`);
});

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

    await admin.messaging().sendEachForMulticast({
      tokens,
      notification: {
        title: "Family Safety alert",
        body: alert.message || "New alert from your child's phone",
      },
      data: { type: alert.type || "info", childId: alert.childId || "" },
    });
  }
);
