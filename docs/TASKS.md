# Task List

## Now

- [x] Create private GitHub repo and push this scaffold
      (`GeniusApk/family_safety-`, note trailing hyphen)
- [ ] Create Firebase project (Auth, Firestore, Functions, FCM)
      — step-by-step in `docs/FIREBASE_SETUP.md`
- [ ] Add parent and child Android apps in Firebase, download configs
- [ ] Deploy Firestore rules/indexes + Cloud Functions
- [ ] Create Cloudflare TURN key, deploy Worker, store secrets
- [ ] Decide product name and age band

## Phase 1

- [x] Parent login (email/password) and family creation
- [x] Child profile creation in parent app
- [x] Pairing flow (6-digit code; QR later) — hashed code, 10-min expiry,
      rate-limited, custom-token device binding
- [x] Child permission wizard (Hindi + English) + permission health
- [x] Usage tracking and daily sync (15-min WorkManager + on-start upload)
- [x] Policy engine: limits, blocked, always allowed, downtime, instant
      block — validated `setPolicy` function, version increment, FCM wake,
      offline enforcement from local PolicyStore
- [x] Overlay block screen
- [x] Parent dashboard with real Firestore data + empty states
- [x] Compile both apps locally (child assembleDebug, parent analyze/test/
      apk all passed 2026-12-31; fixes pushed by Aakib in 3c7390a0)
- [ ] End-to-end test: pair two phones, 30-min limit blocks offline

## Phase 2

- [x] Location service (balanced-power ~5 min/100 m) and today's route
      history, 30-day auto-delete, parent refresh via FCM
- [x] Geofences (home/school/other, 100–1000 m) with enter/exit alerts
- [x] New app / app removed / permission-off / low-battery alerts
- [x] SOS button with location + battery (child confirms first)
- [x] Weekly report (Monday 8am IST function + parent screen with
      client-side fallback)
- [x] Compile Phase 2 locally (both apps passed, no fixes needed, 2026-12-31)
- [ ] End-to-end test: school geofence push within 2 minutes
      (Xiaomi + Samsung) after Firebase setup

## Phase 3

- [x] Child prominent disclosure + consent before permissions,
      re-viewable "What parents can see"
- [x] OEM guides (child in-app auto-detect, parent help, docs/OEM_GUIDES.md)
- [x] Setup checklist + health banner/persistent-notification repair state
- [x] Parent onboarding + pilot feedback (write-only `feedback` rules)
- [x] Privacy policy draft, Play Store pack, pilot plan docs
- [x] Version 0.3.0 both apps
- [ ] Compile Phase 3 locally (Antigravity) — Aakib
- [ ] Host privacy policy + paste URL into phase3_screens.dart — Aakib
- [ ] Recruit 10–20 pilot families, run 14-day pilot — Aakib
- [ ] Play Console: listing, Data safety, declarations, demo video

## Later

- [ ] Website filtering (local VPN DNS)
- [ ] Exam/Study mode templates
- [ ] Live check-in with WebRTC + Cloudflare TURN
