# Firebase Setup — Step by Step

One-time setup for Phase 1. Takes about 20–30 minutes. Do the steps in
order; the apps show a "setup needed" screen until this is done.

> **Cost note:** Cloud Functions require the Firebase **Blaze**
> (pay-as-you-go) plan, so a billing account/card must be attached.
> At pilot scale (a few families) usage stays inside the free quotas,
> but set a budget alert in Google Cloud Console to be safe.

## 1. Create the Firebase project

1. Go to <https://console.firebase.google.com> and sign in.
2. **Add project** → name it e.g. `family-safety` → continue.
3. Google Analytics is optional; you can disable it for the pilot.
4. Wait for the project to be created, then open it.
5. Upgrade to **Blaze**: left sidebar bottom → **Upgrade** → Blaze →
   attach a billing account.
6. Set a budget alert: Google Cloud Console → Billing → Budgets & alerts
   → create a small budget (e.g. ₹500/month) with email alerts.

## 2. Enable Authentication

1. Left sidebar → **Build → Authentication → Get started**.
2. **Sign-in method** tab → enable **Email/Password** (parent login).
3. Also enable **Anonymous** (child phone signs in anonymously before
   pairing, then receives a custom token from the pairing function).

## 3. Create Firestore

1. **Build → Firestore Database → Create database**.
2. Choose **Production mode** (our `firestore.rules` will be deployed).
3. Pick a region close to India, e.g. `asia-south1` (Mumbai). This cannot
   be changed later.

## 4. Add the two Android apps

Package names (must match exactly):

| App | Package name |
|---|---|
| Parent (Flutter) | `com.geniusapk.familysafety.parent` |
| Child (Kotlin) | `com.geniusapk.familysafety.child` |

For each app:

1. Project overview → **Add app → Android**.
2. Enter the package name from the table (nickname optional).
3. **Download `google-services.json`**.
4. Place the file:
   - Parent: `parent_app/android/app/google-services.json`
     (generate platform folders first — see `parent_app/README.md`;
     also set `applicationId = "com.geniusapk.familysafety.parent"` in
     `parent_app/android/app/build.gradle`)
   - Child: `child_app/app/google-services.json`
5. Skip the remaining console steps (Gradle plugin is already wired:
   the child app applies it automatically when the file exists; for the
   parent app add it as below).

`google-services.json` is gitignored in this repo. It is client config,
not a secret, but never commit service-account keys.

### Parent app Gradle plugin (one-time, after `flutter create`)

In `parent_app/android/settings.gradle` (or `build.gradle` for older
templates) make sure the Google services plugin is declared, and in
`parent_app/android/app/build.gradle` apply it:

```groovy
// android/app/build.gradle
plugins {
    id "com.android.application"
    id "com.google.gms.google-services"   // add this line
    id "dev.flutter.flutter-gradle-plugin"
}
```

If `flutterfire configure` is available, running it in `parent_app/`
does this automatically.

## 5. Deploy Firestore rules + indexes

Install the Firebase CLI once: `npm install -g firebase-tools`, then:

```bash
firebase login
cd backend/firebase
firebase use --add        # select your project, alias: default
firebase deploy --only firestore:rules,firestore:indexes
```

## 6. Deploy Cloud Functions

```bash
cd backend/firebase/functions
npm install
cd ..
firebase deploy --only functions
```

This deploys: `createPairingCode`, `redeemPairingCode`, `setPolicy`,
`cleanupOldLocations`, `cleanupPairingData`, `notifyParentOnAlert`.
FCM (push) works automatically once the apps have `google-services.json`;
no extra console switch is needed.

## 7. Build and test the Phase 1 flow

```bash
# Child app (Android Studio: open child_app/, or CLI:)
cd child_app && ./gradlew assembleDebug

# Parent app
cd parent_app
flutter create --platforms=android --project-name family_safety_parent .
git checkout -- lib/main.dart pubspec.yaml   # if flutter create overwrote them
flutter pub get
flutter run
```

Test on two phones (or one phone + emulator):

1. Parent app: sign up → create family → **Add child** → **Pair phone** →
   6-digit code appears (valid 10 minutes).
2. Child app: complete the permission wizard → enter the code → "Paired!"
3. Parent dashboard: child card shows battery, permission health and
   (within ~15 minutes, or after tapping **Sync now** on the child phone)
   today's screen time and top apps.
4. Parent: set a 1-minute limit on an app the child is using, or tap
   **Instant Block** → child phone shows the friendly block screen.
   Calls and the Family Safety app itself always stay usable.
5. Turn off the child phone's internet → limits/downtime still enforce
   offline; usage syncs when internet returns.

## 8. Phase 2: location, places, SOS, weekly report

No extra Firebase setup and **no Google Maps API key** is needed for
Phase 2 — the parent app deep-links to Google Maps. On the child phone:

1. Allow **Location**, then in app settings set location to
   **"Allow all the time"** (background location). Without it, home/school
   geofence alerts will not fire and the parent gets a permission alert.
2. Allow **Notifications** so the persistent protection notification and
   SOS confirmation stay visible.
3. Parent app → **Places** → add Ghar (Home) and School. Use
   "bachche ki abhi ki location" while the child is at that place, or type
   latitude/longitude manually. Radius 100–1000 m (200–300 m works well
   for a school).
4. Parent app → **Location** shows last location, battery and today's
   route; **Refresh location** asks the child phone for a fresh fix.
5. Child app → **SOS** button sends location + battery after a confirm tap.
6. Weekly report is generated every Monday 8am IST by the `weeklyReport`
   function (redeploy functions to enable it) and also computed in-app as
   a fallback.

Location points auto-delete after 30 days (`cleanupOldLocations`).

## Troubleshooting

- **"Firebase setup needed" screen** — `google-services.json` missing or
  in the wrong folder; rebuild after placing it.
- **Pairing code error** — code expired (10 min), already used, or
  functions not deployed. Generate a fresh code from the parent app.
- **Permission denied in Firestore** — rules not deployed, or the child
  phone paired before rules deploy; unpair by deleting the device doc in
  the console and pair again.
- **Functions deploy fails with billing error** — project is not on Blaze.
- **No usage data** — Usage Access permission is off on the child phone,
  or the phone has not synced yet (open child app → Sync now).
