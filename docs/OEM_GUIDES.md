# OEM Setup Guides (battery-kill fixes)

Many Indian-market phones aggressively kill background apps. Without
these one-time steps, limits, location and geofence alerts silently
stop. The same steps are built into the child app (Setup checklist +
phone guide, auto-detected brand) and the parent app (help icon on the
dashboard). Always also grant: Usage Access, Display over other apps,
Accessibility (app detection), Location **Allow all the time**, and
Notifications.

## Xiaomi / Redmi / Poco (MIUI / HyperOS)
1. Settings → Apps → Family Safety Child → **Autostart ON**
2. Settings → Apps → Family Safety Child → Battery saver → **No restrictions**
3. Recent apps → long-press Family Safety Child → **Lock**
4. Location permission → **Allow all the time**

## Samsung (One UI)
1. Settings → Apps → Family Safety Child → Battery → **Unrestricted**
2. Settings → Battery → Background usage limits → **Never sleeping apps** → add Family Safety Child
3. Recents → tap app icon → **Keep open**
4. Location permission → **Allow all the time**

## Oppo / Realme / OnePlus (ColorOS)
1. Settings → Apps → Family Safety Child → Battery usage → **Allow background activity ON**
2. Settings → Apps → **Auto launch / Startup manager** → Family Safety Child ON
3. Recent apps → **Lock** the app
4. Location permission → **Allow all the time**

## Vivo / iQOO (Funtouch / OriginOS)
1. Settings → Battery → Background power consumption management → **Allow** Family Safety Child
2. iManager → App manager → **Autostart manager** → Family Safety Child ON
3. Recent apps → **Lock** the app
4. Location permission → **Allow all the time**

## Pixel / stock Android
1. Settings → Apps → Family Safety Child → App battery usage → **Unrestricted**
2. Location permission → **Allow all the time**

## Other brands
1. Battery → **Unrestricted / No restrictions** for the app
2. Autostart/Startup manager (if present) → ON
3. Lock the app in Recents
4. Location → **Allow all the time**

## Verify it worked
- Child app Setup checklist shows all ✓
- Persistent "Family Safety is on" notification stays visible
- Restart the phone: notification returns on its own
- Parent dashboard shows fresh battery/location within ~15 minutes
