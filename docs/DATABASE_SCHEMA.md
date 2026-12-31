# Database Schema (Firestore)

```text
families/{familyId}
  ownerUid, name, plan, parentFcmTokens [token], createdAt

families/{familyId}/children/{childId}
  name, ageBand, pairedDeviceId, createdAt

devices/{deviceId}                      # created by redeemPairingCode only
  familyId, childId, model, androidVersion, appVersion, batteryPercent,
  fcmToken, pairedAt, lastSeenAt,
  permissionHealth { usageAccess, accessibility, overlay,
  location, batteryExemption }

policies/{childId}                      # written only via setPolicy function
  familyId, childId, version,
  appLimitsMinutes { packageName: minutesPerDay },
  blockedApps [packageName], alwaysAllowedApps [packageName],
  downtime [{ name, daysOfWeek [1=Mon..7=Sun],
              startMinuteOfDay, endMinuteOfDay }],
  instantBlock, updatedAt

pairingCodes/{codeId}                   # server-only, never client-readable
  familyId, childId, codeHash (salted SHA-256), salt, createdBy,
  createdAt, expiresAt (10 min), used, usedByDeviceId

pairingAttempts/{ipHash}                # server-only rate-limit records
  attempts [epochMillis], updatedAt

usageDaily/{childId}_{yyyy-MM-dd}
  familyId, childId, date, totalMinutes,
  apps { packageName: minutes }, updatedAt

locations/{childId}/points/{pointId}
  familyId, lat, lng, accuracyMeters, recordedAt  # auto-delete after 30 days

geofences/{childId}/places/{placeId}
  familyId, name, lat, lng, radiusMeters, alertOnEnter, alertOnExit

alerts/{familyId}/items/{alertId}
  type, childId, message, createdAt, read
  # type: new_app | app_removed | permission_off | geofence_enter |
  #       geofence_exit | low_battery | sos | limit_reached

sessions/{sessionId}                      # Phase 5 live check-in
  familyId, childId, status, createdBy, createdAt, expiresAt
sessions/{sessionId}/signaling/{docId}    # offer / answer / ICE candidates
```

## Access rules summary

- A parent can read/write only their own family data.
- A child device token can write only its own usage, location and alerts.
- Policies are writable by the parent, readable by the paired child device.
- Location points are deleted after 30 days by a scheduled Cloud Function.
