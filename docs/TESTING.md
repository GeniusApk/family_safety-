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
