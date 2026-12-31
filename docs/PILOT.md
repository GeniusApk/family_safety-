# 14-Day Pilot Plan (10–20 families)

Goal: prove parents can set up without help, stay active to day 14,
and would pay. **Before recruiting:** Firebase setup complete
(`docs/FIREBASE_SETUP.md`), two-phone test passed, privacy policy
hosted. Do not pilot on a backend that is not live.

## Who to recruit
Parents of 10–16-year-olds, mix of Xiaomi/Samsung/Oppo/Vivo/Realme,
at least 3 Hindi-first parents. Friends/family/colleagues first;
school-gate/WhatsApp groups second. Aim 15 families, expect dropouts.

## Recruitment message (WhatsApp, copy-paste)

Hindi:
> Namaste! Main ek app bana raha hoon jisse parents bachche ke phone
> par study time ke liye app limits laga sakte hain, location aur
> ghar/school pahunchne ke alerts milte hain. App chhupa nahi hota —
> bachche ko sab saaf dikhta hai, messages/chats bilkul nahi padhe
> jate. Kya aap 14 din free try karenge? Setup me main madad karunga,
> aur aapki raay se app behtar hoga. 🙏

English:
> Hi! I'm building an app that lets parents set study-time app limits
> on their child's phone, with location and home/school arrival
> alerts. Nothing is hidden from the child, and messages/chats are
> never read. Would you try it free for 14 days? I'll help with
> setup, and your feedback will shape the app. 🙏

## Setup session checklist (per family, ~15 min)
- [ ] Parent account created, child profile added
- [ ] Child app installed; disclosure read WITH the child; consent tap
- [ ] Pairing code entered; dashboard shows the child
- [ ] All permissions ON (child Setup checklist all ✓)
- [ ] OEM guide steps done for that brand (`docs/OEM_GUIDES.md`)
- [ ] Test: 1-min limit blocks; location refresh works; SOS test
- [ ] Note phone brand/model + setup time + where they got stuck

## Check-ins (WhatsApp, 2 minutes each)
- **Day 1:** Setup theek chala? Koi alert miss hua? Bachche ka reaction?
- **Day 3:** Limits/downtime use kiye? Location sahi dikh raha hai?
- **Day 7:** Sabse kaam ki cheez kya lagi? Kya pareshan karta hai?
- **Day 14:** Aage use karenge? ₹149/month ya ₹999/year hota to lete?
  Kisi aur parent ko recommend karenge?

## Success metrics (go / no-go)
- ≥10 families still active on day 14
- ≥70% finished setup without developer help (after first session)
- ≥5 parents say they would pay
- Geofence alert within 2 minutes on Xiaomi + Samsung
- No "app band ho gaya" (OEM kill) unresolved >24h

## Feedback log template
| Date | Family | Phone | Issue / praise | Severity | Action |
|---|---|---|---|---|---|
| | | | | | |

In-app feedback lands in Firestore `feedback` collection (console).

## Tell parents honestly (known limitations)
- Pilot version hai — kabhi alert late ho sakta hai, khaaskar kuch
  phones background apps band kar dete hain; setup guide isiliye hai.
- Location ~5 minute me update hota hai, live GPS tracking nahi hai.
- Messages/chats hum kabhi nahi padhte — ye jaan-bujh kar hai.
- Data sirf aapko dikhta hai; location history 30 din me delete.
- Problem ho to WhatsApp par message karein, hum fix karenge.
