# Architecture

```mermaid
flowchart LR
    subgraph Parent["Parent Phone — Flutter App"]
        P1[Login and Family Setup]
        P2[QR / Code Pairing]
        P3[Dashboard and Reports]
        P4[App Limits and Downtime]
        P5[Live Location and Geofence]
        P6[Alerts and Weekly Report]
    end

    subgraph Backend["Firebase Backend"]
        B1[Firebase Auth]
        B2[(Firestore: Policies, Usage, Locations, Alerts)]
        B3[Cloud Functions: Validation, Reports, Cleanup]
        B4[FCM Push Alerts]
        B5[Security Rules: Family-only Access]
    end

    subgraph Child["Child Phone — Native Kotlin App"]
        C1[Permission Wizard Hindi/English]
        C2[UsageStatsManager Tracking]
        C3[Accessibility App Detection]
        C4[Overlay Block Screen]
        C5[Location and Geofence Service]
        C6[SOS and Permission Health]
        C7[(Local Policy Store — Offline Enforcement)]
    end

    Parent -->|Set limits, schedules, geofences| Backend
    Backend -->|Policy sync + FCM wake-up| Child
    Child -->|Usage, location, alerts, battery| Backend
    Backend -->|Dashboard data + instant alerts| Parent
    C7 --> C3
    C7 --> C4
```

## Data flow

1. Parent sets an app limit or downtime schedule.
2. Policy is saved in Firestore with a version number.
3. FCM wakes the child app, which downloads and stores the policy locally.
4. Child app enforces limits offline and uploads usage, location and alerts.
5. Parent sees the dashboard update and receives instant alerts.

## Golden rule

Blocking must work offline on the child phone. The server is only for sync,
reports and alerts — never for moment-to-moment enforcement.

## Live check-in (Phase 5)

Parent creates a session document in Firestore and sends FCM. Child phone
shows a visible incoming check-in. On accept, both sides exchange SDP
offer/answer and ICE candidates through Firestore subcollections. Media flows
peer-to-peer when possible and through Cloudflare TURN only when NAT blocks
the direct path. See `CLOUDFLARE_TURN.md`.
