# Family Safety — Parent App (Flutter)

Phase 1: email/password login, family + child profiles, 6-digit pairing
code, live Firestore dashboard (screen time, top apps, battery, last
location, permission health, alerts), app limits / blocked /
always-allowed, downtime schedules and Instant Block — all policy writes go
through the validated `setPolicy` Cloud Function.

Phase 2: live location + today's route (Open in Google Maps deep link —
no Maps API key needed yet; embedded map comes later), home/school places
(geofences), filterable alerts with SOS highlighting, and weekly report.

If Firebase is not configured, the app shows a setup-needed screen instead
of crashing.

## First run

Platform folders are generated and committed. If you ever need to regenerate:

```bash
flutter create --platforms=android --project-name family_safety_parent .
flutter pub get
```

Note: `flutter create .` may regenerate `lib/main.dart` and `pubspec.yaml`.
If it does, restore them from git:

```bash
git checkout -- lib/main.dart pubspec.yaml
flutter pub get
```

Then:

1. In `android/app/build.gradle`, set
   `applicationId = "com.geniusapk.familysafety.parent"`.
2. Follow `../docs/FIREBASE_SETUP.md` to create the Firebase project, add
   this Android app and place `google-services.json` in `android/app/`
   (gitignored — never commit service-account keys).
3. Add the Google services Gradle plugin as described in the setup doc.
4. Run:

```bash
flutter run
```

## Flow to test

Sign up → create family → Add child → Pair phone (6-digit code) → enter the
code in the child app → dashboard shows usage/battery/permission health →
set an app limit or Instant Block and watch the child phone react.
