# Google Play Policy Checklist

Monitoring apps are allowed only for parents monitoring their children (or
enterprise device management), with strict requirements.

- [ ] Market only as parental control for parents/guardians
- [ ] Never present as spying or secret surveillance
- [ ] Never hide or cloak tracking behaviour
- [x] Persistent notification while the child app runs (shows repair state if setup incomplete)
- [ ] Unique, clearly identifying app icon on the child phone
- [ ] Disclose all monitoring functionality in the Play listing
- [x] Prominent in-app disclosure and consent before permissions (Phase 3, Hindi+English)
- [x] `isMonitoringTool` manifest flag = child_monitoring (verified Phase 3)
- [x] Accessibility declaration text + demo video script (`docs/PLAY_STORE.md`); video recording pending
- [x] Background location declaration text (`docs/PLAY_STORE.md`)
- [x] Data safety answers drafted (`docs/PLAY_STORE.md`); enter in Console at submission
- [ ] Privacy policy URL live before submission (draft: `docs/PRIVACY_POLICY.md`)
- [ ] No linking to non-compliant APKs outside Play
- [ ] Families policy compliance if targeting children

Reference: Google Play Malware / Stalkerware policy and the
`isMonitoringTool` flag help article.
