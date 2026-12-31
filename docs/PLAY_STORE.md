# Play Store Submission Pack (Phase 3)

Everything needed to fill Play Console. Product name is still a
placeholder ("Family Safety") — finalise before submission and keep
parent + child app names consistent. Host `docs/PRIVACY_POLICY.md`
first; Play requires a live privacy-policy URL.

## Listing copy

**Title (≤30 chars):** Family Safety: Parental Control → shorten to fit,
e.g. `Family Safety Parental` (count before submitting).

**Short description (≤80 chars):**
`App limits, study time, location & alerts for parents. Hindi + English.`

**Full description (English, with required monitoring disclosure):**

> Family Safety helps parents guide their child's phone use — openly,
> never secretly.
>
> **Monitoring disclosure:** The companion Family Safety Child app,
> installed by a parent/guardian on their child's phone, collects app
> usage (which apps, how long), location, geofence arrival/departure,
> battery level and permission status, and shares them only with that
> child's parent. It applies parent-set app limits, study downtime and
> blocking. It does NOT read messages, chats, calls, photos,
> passwords, OTPs or notification content. The child app is always
> visible with an icon and a persistent notification, and shows the
> child a clear disclosure of what parents can see.
>
> Features: app limits & Always Allowed list, study/bedtime downtime,
> Instant Block, live location & today's route, home/school geofence
> alerts, new-app alerts, permission-off alerts, low-battery alerts,
> SOS from the child, weekly report. Hindi + English throughout.

**Hindi short description:**
`Parents ke liye app limits, study time, location aur alerts. Hindi + English.`

## Data safety form answers

| Question | Answer |
|---|---|
| Data collected | Location (precise), App activity (app usage), Device info (model, battery, Android/app version), Personal info (parent email, child name entered by parent) |
| Data shared | No data sold/shared for ads. Processed by Google Firebase as service provider |
| Purpose | App functionality (parental control), account management |
| Encrypted in transit | Yes (TLS) |
| Deletion | Parents can unpair/delete child profile; full deletion on request (privacy policy) |
| Location retention | Auto-delete after 30 days |
| Ads | No ads; no data used for advertising |

Match every answer to `docs/PRIVACY_POLICY.md` before submitting.

## Accessibility API declaration

> Family Safety Child is a parental-control app. It uses the
> Accessibility API only to detect which app is in the foreground
> (window-state events) so parent-set app limits, downtime and
> blocking can be applied in real time. The service is configured
> with `canRetrieveWindowContent=false`; it cannot and does not read
> messages, chats, passwords or any screen content. The child sees a
> prominent disclosure before setup, a visible icon and a persistent
> notification at all times. Manifest declares
> `isMonitoringTool=child_monitoring`.

**Demo video script (record on a real phone, ~60–90s):**
1. Open child app → show disclosure screen (what parents can see /
   never collected) → tap "I understand".
2. Show setup checklist; enable Accessibility and show the service
   description text in Android settings.
3. Parent phone: set a 1-minute limit for a game.
4. Child phone: open the game → friendly block screen appears.
5. Show persistent notification + visible icon; open "What parents
   can see" again.
6. Parent dashboard shows usage; child presses SOS → parent alert.

## Background location declaration

> Background location is required so parents receive home/school
> geofence arrival alerts and can see their child's location for
> safety even when the child app is not open. Updates are
> balanced-power (~5 min / 100 m). Location sharing is disclosed to
> the child in-app and in the persistent notification, requires
> "Allow all the time" granted in system settings, and history
> auto-deletes after 30 days.

## Other declarations / notes

- `isMonitoringTool` manifest metadata = `child_monitoring` (child app).
- Target audience: parents/guardians. The child app is not directed
  at children for entertainment; review Designed for Families /
  Families policy applicability before opting in — parental-control
  apps have specific requirements; do not market to children.
- Review notes for Google reviewers (fill placeholders):
  - Test parent account: `TODO(Aakib): email + password for reviewer`
  - Pairing: parent app → Add child → pairing code → enter in child app
  - Child app disclosure appears before any permission request
  - Firebase backend must be live before submission
- No linking to APKs outside Play; no stealth/spy marketing anywhere.
- Screenshots needed: parent dashboard, limits, location, alerts;
  child disclosure, checklist, block screen. Feature graphic + icon
  (512×512) still to design.
