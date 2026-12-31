# Privacy Policy — Family Safety

> **Status: draft ready to host.** Before Play submission, host this page
> at a public URL, fill the contact placeholder, and paste the URL into
> `parent_app/lib/phase3_screens.dart` (`privacyPolicyUrl`) and the Play
> Console listing. Last updated: 2026-12-31. Version 0.3.0 (pilot).

Family Safety is a parental-control app. A parent/guardian installs the
parent app on their own phone and the Family Safety Child app on their
child's phone. The child app is never hidden: it shows an icon, a
persistent notification, and a disclosure screen explaining exactly
what the parent can see. This policy explains what data is collected,
why, and how long it is kept.

## Data we collect

Only the data needed for the features the parent turns on:

| Data | Why | Where it goes |
|---|---|---|
| Parent email + password (hashed by Firebase Auth) | Parent account login | Firebase Authentication |
| Child profile name + age band (entered by parent) | Identify the child in the parent app | Firestore |
| App usage (app name/package + minutes per day) | Screen-time reports, app limits, downtime | Firestore |
| Location (latitude/longitude, accuracy, time) while paired | Live location, route history, home/school geofence alerts, SOS | Firestore |
| Geofence places (name, coordinates, radius) set by parent | Arrival/departure alerts | Firestore |
| Battery level, device model, Android version, app version | Parent dashboard, low-battery alerts, support | Firestore |
| Permission status (on/off only, e.g. location, usage access) | Tell the parent if protection stopped working | Firestore |
| Alerts (new app installed/removed, permission off, geofence, low battery, SOS) | Notify the parent | Firestore + FCM push |
| Pilot feedback (rating + message, if the parent sends it) | Improve the app during pilot | Firestore |

## Data we NEVER collect

- Messages, chats (including WhatsApp), calls or call logs
- Photos, camera images, microphone audio
- Passwords, OTPs, banking or payment information
- Notification content
- Contacts, files, or browsing history

The child app's Accessibility service only detects which app is in the
foreground (to apply parent-set limits). It is configured with
`canRetrieveWindowContent=false` and cannot read screen content.

## How data is used and shared

- Data is used only to provide parental-control features to the
  child's own parent/guardian. Each family can access only its own
  data (enforced by Firestore security rules).
- We do **not** sell personal data. We do **not** show ads to
  children and do not use child data for advertising.
- Data is processed by Google Firebase (Authentication, Firestore,
  Cloud Functions, Cloud Messaging) as our service provider.
- Push notifications are delivered via Firebase Cloud Messaging.

## Retention and deletion

- Location history is automatically deleted after **30 days**.
- Daily usage, alerts and weekly reports are kept while the family
  account exists, so parents can see trends.
- A parent can delete a child profile / unpair a device in the app,
  and can request full account and data deletion by contacting us
  (below). We delete the family's data within 30 days of a verified
  request.
- Uninstalling the child app stops all collection from that phone.

## Children

Family Safety is for parents/guardians to manage their own child's
device. The child is shown a clear disclosure in Hindi and English
before setup and can re-open "What parents can see" at any time. We
collect the minimum child data needed for the features above and
nothing listed in "Data we NEVER collect".

## Security

- Pairing uses a short-lived, hashed 6-digit code; child devices get
  scoped credentials that can only write their own child's data.
- Policies are validated server-side; secrets never ship in the apps.
- Data is encrypted in transit (TLS) and at rest by Firebase.

## Contact

TODO(Aakib): add a real support email here before publishing, e.g.
`support@your-domain.example`. Parents can use it for questions,
data-access and deletion requests.

## Changes

We will update this page and the "Last updated" date when the policy
changes, and notify parents in the app for material changes.
