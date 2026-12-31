# Testing Checklist

## Devices

- [ ] Xiaomi (MIUI/HyperOS) — battery killer, autostart permission
- [ ] Samsung (One UI)
- [ ] Oppo / Vivo / Realme (ColorOS/Funtouch)
- [ ] Pixel / stock Android

## Core flows

- [ ] Pairing with QR and with 6-digit code
- [ ] Permission wizard completes in Hindi and English
- [ ] App limit blocks offline after limit is reached
- [ ] Always Allowed app opens during downtime
- [ ] Instant Block works and unblocks cleanly
- [ ] Usage report matches Android Digital Wellbeing within ~5 minutes
- [ ] Geofence enter/exit alert within 2 minutes
- [ ] New app install alert reaches parent
- [ ] Permission turned off alert reaches parent
- [ ] SOS sends location
- [ ] Child app survives reboot and re-applies policy
- [ ] Low battery alert

## Live check-in (Phase 5)

- [ ] Same Wi-Fi call connects without TURN
- [ ] Wi-Fi vs mobile data call connects
- [ ] Both on mobile data connects via TURN
- [ ] Forced relay (`iceTransportPolicy: relay`) proves TURN works
- [ ] Camera/mic indicators visible on child phone
- [ ] Session auto-stops at time limit
- [ ] Wrong credentials rejected, expired credentials refreshed

## Phase 3 — disclosure, OEM guides, pilot readiness

- [ ] Fresh install: disclosure shows BEFORE any permission request
- [ ] Consent tap required; pairing/permissions unreachable before it
- [ ] "What parents can see" re-opens disclosure after consent
- [ ] Setup checklist ticks update live as permissions are granted
- [ ] OEM guide matches phone brand; autostart/battery buttons open
      a settings screen (or app-settings fallback), never crash
- [ ] Health banner + notification show repair state when a
      permission is turned off; tapping notification opens the app
- [ ] Parent: onboarding opens from login; OEM help + feedback screens
      open from dashboard; feedback writes to Firestore `feedback`
- [ ] Version shows 0.3.0 in both apps
