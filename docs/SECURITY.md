# Security and Privacy

## Principles

- Collect the minimum data needed for family safety.
- The child always knows the app is running: visible icon, persistent
  notification, clear disclosure in Hindi + English.
- No hidden mode, no secret camera/mic, no reading chats or SMS.
- No sale of child data. No targeted ads to children.

## Threats we design against

| Threat | Mitigation |
|---|---|
| Parent account takeover | OTP/strong auth, new-login alerts, session management |
| Child device token leak | Short-lived tokens, device-bound rules, revoke on unpair |
| Firestore data leak | Family-scoped security rules, tests for cross-family access |
| TURN credential abuse | Short-lived credentials minted server-side, key never in app |
| Location history exposure | 30-day auto-delete, family-only access, no public links |
| OTP/banking leakage | Never sync notification content |
| Bypass attempts | Permission-health alerts to parent, honest limits in UI |

## Secrets handling

- TURN key, Firebase service account and API secrets live only in server
  secret stores (Worker secrets, Functions config).
- Never commit `google-services.json` service-account keys, `.env` files or
  TURN secrets to GitHub. `google-services.json` client config is not a
  secret, but keep the repo private anyway.
- Rotate any secret that was ever shared in chat or committed.

## Live check-in guardrails (Phase 5)

- Visible banner and camera/mic indicators, never hidden
- Parent re-authentication before a session
- Encrypted WebRTC media, TURN relay only when needed
- Short session timeout, no recording by default
- Complete audit log visible to the family
