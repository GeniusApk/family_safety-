# Phases and Roadmap

## Phase 0 — Foundation (current)

- [x] Product docs: PRD, architecture, schema, security, Play policy
- [x] Monorepo structure
- [x] Child app skeleton: permissions, policy engine, block screen
- [x] Parent app skeleton: dashboard UI
- [x] Firestore security rules draft
- [x] Cloudflare TURN credential Worker
- [ ] Create Firebase project and add `google-services.json` files
- [ ] Create Cloudflare TURN key and deploy Worker with secrets

## Phase 1 — MVP core (weeks 1–4)

- Parent login (phone OTP / email)
- Family and child profile creation
- QR / 6-digit code pairing
- Child permission wizard in Hindi + English
- Usage tracking with UsageStatsManager
- Daily screen-time report sync to Firestore
- App limits, blocked apps, Always Allowed list
- Overlay block screen with friendly message
- Downtime schedules: school, study, bedtime
- Instant Block / Focus Mode

Acceptance: parent sets a 30-minute limit for a game; child phone blocks it
offline after the limit, and the report shows correct usage.

## Phase 2 — Location and alerts (weeks 5–6) — code done, testing pending

- [x] Live location with balanced-power updates (~5 min / 100 m)
- [x] Route history for today, auto-delete after 30 days
- [x] Home/school geofences with enter/exit alerts
- [x] New app installed / removed alerts
- [x] Permission turned off alerts
- [x] Low battery alerts (<=15%, max once per 6 hours)
- [x] SOS button with location + battery
- [x] Weekly report for parents (Monday 8am IST)
- [ ] Local compile + two-phone test after Firebase setup

Acceptance: child enters school geofence, parent gets push within 2 minutes
on a Xiaomi and a Samsung phone.

## Phase 3 — Pilot and Play readiness (weeks 7–8)

- Test on Xiaomi, Samsung, Oppo, Vivo, Realme, Pixel
- Fix OEM battery-kill issues with per-brand setup guides
- Pilot with 10–20 families for 14 days
- Privacy policy, Data safety form, Accessibility declaration video
- `isMonitoringTool` manifest flag and prominent disclosure screens

Go criteria: 10+ families active on day 14, 70%+ parents finish setup without
help, 5+ parents willing to pay.

## Phase 4 — Online safety

- Website filtering with local VPN DNS blocking and category lists
- Exam Mode and Study Mode templates
- On-device inappropriate-image detection, alert-only reporting
- WhatsApp alert delivery for parents who miss push notifications

## Phase 5 — Live check-in (transparent only)

- Parent requests live check-in; child phone shows a clear banner
- Two-way audio/video with visible camera/mic indicators
- Screen-share help session with child approval and one-tap stop
- Safety keyword alerts: on-device detection, minimal alert category only,
  never full chat history; banking/OTP/password apps always excluded
- WebRTC media, Cloudflare TURN relay, encrypted streaming
- Parent re-authentication, session timeout, full audit log
- No recording by default, no hidden mode, no consent bypass

## Out of scope forever

- Hidden/stealth mode
- Secret remote camera or ambient listening
- Reading SMS, calls or social-media chats
- Notification content syncing (OTP/banking risk)
- Selling child data or targeted ads to children
