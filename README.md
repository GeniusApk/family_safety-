# Family Safety

Transparent family safety and parental control app for Indian parents.

Hindi + English parental control for parents of 10–16 year olds: study downtime,
app limits, live location, school/home geofence alerts, new-app alerts and a
visible live check-in — with simple onboarding that works on Xiaomi, Oppo,
Vivo, Realme and Samsung phones.

> This is **not** a spy app. The child app stays visible, shows a persistent
> notification while protection runs, and never hides camera/mic/screen
> indicators or bypasses Android consent prompts.

## Monorepo structure

```text
family_safety/
├── parent_app/          # Flutter parent app
├── child_app/           # Native Kotlin child app (Android)
├── backend/firebase/    # Firestore rules + Cloud Functions
├── cloudflare-worker/   # Cloudflare TURN credential Worker
└── docs/                # PRD, phases, architecture, schema, security
```

## Tech stack

- **Parent app:** Flutter
- **Child app:** Native Kotlin (Accessibility, UsageStats, overlay, location)
- **Backend:** Firebase Auth, Firestore, Cloud Functions, FCM
- **Live video/audio:** WebRTC + Cloudflare TURN (see `docs/CLOUDFLARE_TURN.md`)

## Golden rule

Blocking must work **offline** on the child phone. The server is only for
sync, reports and alerts — never for moment-to-moment enforcement.

## Docs

- [PRD](docs/PRD.md)
- [Phases and roadmap](docs/PHASES.md)
- [Architecture](docs/ARCHITECTURE.md)
- [Database schema](docs/DATABASE_SCHEMA.md)
- [Security and privacy](docs/SECURITY.md)
- [Play Store policy checklist](docs/PLAY_POLICY.md)
- [Cloudflare TURN setup](docs/CLOUDFLARE_TURN.md)
- [Testing checklist](docs/TESTING.md)
- [Task list](docs/TASKS.md)

## Status

Phase 0/1 scaffold: docs, project structure, child-app permission and policy
skeleton, parent-app dashboard skeleton, Firestore rules, TURN Worker.
Firebase project connection and pairing flow are next.
