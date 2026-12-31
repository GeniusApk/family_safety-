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
- [ ] Compile both apps locally, fix first build errors
- [ ] End-to-end test: pair two phones, 30-min limit blocks offline

## Phase 2

- [ ] Location service and route history
- [ ] Geofences and alerts
- [ ] New app / permission / battery alerts
- [ ] SOS
- [ ] Weekly report

## Later

- [ ] Website filtering (local VPN DNS)
- [ ] Exam/Study mode templates
- [ ] Live check-in with WebRTC + Cloudflare TURN
- [ ] Play Store submission pack
