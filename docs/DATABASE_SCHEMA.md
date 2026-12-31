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
  location, backgroundLocation, notifications, batteryExemption },
  lastLocation { lat, lng, accuracyMeters, recordedAt },  # Phase 2
  lastPlace (place name or null)                           # Phase 2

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

locations/{childId}/points/{pointId}    # Phase 2
  familyId, childId, lat, lng, accuracyMeters, recordedAt
  # balanced-power ~5 min/100 m; auto-delete after 30 days

geofences/{childId}/places/{placeId}    # Phase 2
  familyId, childId, name, type (home|school|other), lat, lng,
  radiusMeters (100–1000 in UI), alertOnEnter, alertOnExit, updatedAt

alerts/{familyId}/items/{alertId}
  type, childId, message (Hindi + English), createdAt, read,
  optional: packageName | permission | placeId, placeName |
            lat, lng, accuracyMeters, batteryPercent (SOS)
  # type: new_app | app_removed | permission_off | geofence_enter |
  #       geofence_exit | low_battery | sos | limit_reached | info

weeklyReports/{childId}_{weekStart}     # Phase 2, function-written only
  familyId, childId, childName, weekStart, weekEnd, totalMinutes,
  dailyAverageMinutes, activeDays, topApps [{packageName, minutes}],
  createdAt

sessions/{sessionId}                      # Phase 5 live check-in
  familyId, childId, status, createdBy, createdAt, expiresAt
sessions/{sessionId}/signaling/{docId}    # offer / answer / ICE candidates
```

## Access rules summary

- A parent can read/write only their own family data.
- A child device token can write only its own usage, location and alerts.
- Policies are writable by the parent, readable by the paired child device.
- Location points are deleted after 30 days by a scheduled Cloud Function.
