# Firebase Backend

Full step-by-step setup (project creation, Android apps, config files,
deploy commands) is in [`../../docs/FIREBASE_SETUP.md`](../../docs/FIREBASE_SETUP.md).

## What lives here

- `firestore.rules` — family-scoped access. Parents own their family data;
  child devices (custom-token claims `role/familyId/childId/deviceId`) can
  only write their own usage, location points, alerts and device heartbeat.
  Pairing codes are never client-readable.
- `firestore.indexes.json` — composite indexes the pairing functions need.
- `functions/index.js` — Cloud Functions (Node 20, v2):
  - `createPairingCode` — parent-only; 6-digit code, salted hash stored,
    10-minute expiry, rate-limited, previous unused codes invalidated.
  - `redeemPairingCode` — child redeems code, device record created,
    returns a custom token with family/child/device claims.
  - `setPolicy` — validated policy writes (limits, blocked, always-allowed,
    downtime, instant block), version increment, FCM wake to child device.
  - `cleanupOldLocations` — daily, deletes location points older than 30 days.
  - `cleanupPairingData` — daily, deletes expired pairing codes.
  - `notifyParentOnAlert` — FCM push to parent tokens on new alert,
    prunes dead tokens.

## Deploy

```bash
cd backend/firebase
firebase deploy --only firestore:rules,firestore:indexes
cd functions && npm install && cd ..
firebase deploy --only functions
```

Note: Cloud Functions require the Firebase **Blaze** (pay-as-you-go) plan.
Usage at pilot scale stays inside the free quotas, but a billing account
must be attached. Never commit service-account keys.
