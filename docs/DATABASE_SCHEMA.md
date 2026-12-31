# Database Schema (Firestore)

```text
families/{familyId}
  ownerUid, plan, createdAt

families/{familyId}/children/{childId}
  name, ageBand, pairedDeviceId, createdAt

devices/{deviceId}
  familyId, childId, model, androidVersion, batteryPercent,
  lastSeenAt, permissionHealth { usageAccess, accessibility, overlay,
  location, batteryExemption }

policies/{childId}
  version, appLimits { packageName: minutesPerDay },
  blockedApps [packageName], alwaysAllowed [packageName],
  downtime [{ name, days, startTime, endTime }], updatedAt

usageDaily/{childId}_{yyyy-MM-dd}
  familyId, childId, date, totalMinutes,
  apps { packageName: minutes }, updatedAt

locations/{childId}/points/{pointId}
  lat, lng, accuracyMeters, recordedAt   # auto-delete after 30 days

geofences/{childId}/places/{placeId}
  name, lat, lng, radiusMeters, alertOnEnter, alertOnExit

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
