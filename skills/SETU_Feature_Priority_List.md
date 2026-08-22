# SETU — Detailed Feature List (Priority Order)

Based on the problem statement first (offline triage), then token/referral, then supporting systems.

---

## Priority 1 — Core Offline Product (Must work with zero internet)

These are the features the problem asks for.

| # | Feature | What it means | Status target |
|---|---------|---------------|---------------|
| 1 | **Offline triage flow** | Enter symptoms/vitals without internet | Must work |
| 2 | **Guided danger-sign questions** | Yes / No / Unknown for IMCI signs | Must work |
| 3 | **Vitals entry** | Temp, respiratory rate, MUAC, etc. | Must work |
| 4 | **Human Gate** | ASHA reviews/edits before final decision | Must work |
| 5 | **Rule engine flagging** | Deterministic Red / Yellow / Green | Must work |
| 6 | **Referral note** | Short note PHC doctor can use | Must work |
| 7 | **Local save** | Visit + result stored on phone | Must work |
| 8 | **Manual text entry** | Full flow works without voice | Must work |

**Why first:** This is the actual offline clinical product. Voice can be incomplete; this cannot.

---

## Priority 2 — Token / Referral Ticket (Offline-issued)

| # | Feature | What it means | Status target |
|---|---------|---------------|---------------|
| 9 | **Create referral ticket after flag** | Ticket ID linked to visit | Must work |
| 10 | **Show ticket to ASHA/patient** | Big flag + note + ticket code | Must work |
| 11 | **QR code for ticket** | PHC can scan/open later | Must work |
| 12 | **Short code** | Easy to read/share offline | Must work |
| 13 | **Ticket stored locally** | Available without internet | Must work |
| 14 | **Optional patient identity on ticket** | Name/age/ABHA ref if entered | Should work |

**Why second:** This connects ASHA output to the next care step (doctor/PHC).

---

## Priority 3 — Identity (ABHA / Patient Confirm)

| # | Feature | What it means | Status target |
|---|---------|---------------|---------------|
| 15 | **Create/select patient** | Local patient record | Must work |
| 16 | **Optional ABHA entry** | Manual type + consent | Should work |
| 17 | **Patient confirm card** | Name, age, sex, photo placeholder | Should work |
| 18 | **Search patient locally** | Find previous patients offline | Should work |
| 19 | **QR scan for local patient/ticket** | Faster identify | Nice if time |

**Note:** Full official ABHA API is later. Manual ABHA is enough now.

---

## Priority 4 — Voice (Important, but not blocking core)

| # | Feature | What it means | Status target |
|---|---------|---------------|---------------|
| 20 | **Form Mic** | Dictate into triage fields | Build when inference works |
| 21 | **External model path / pack** | Model not inside APK | In progress |
| 22 | **ASR → draft text** | Transcript into form | Needs real inference |
| 23 | **Confidence + fallback** | Low confidence → manual edit | Required with voice |
| 24 | **Live Talk mic mode** | Conversation transcripts | After form mic works |
| 25 | **Dual language selectors** | My lang / Other lang | With Live Talk |

**Current truth:** Voice is blocked on missing inference runtime.  
Core offline triage must not wait for it.

---

## Priority 5 — Sync when Internet Returns

| # | Feature | What it means | Status target |
|---|---------|---------------|---------------|
| 26 | **Outbox queue** | Pending visits/tickets | Must design/build |
| 27 | **Push sync** | Upload when online | Should work |
| 28 | **Pull sync** | Doctor status/notes back | Should work |
| 29 | **Sync status UI** | Pending / Synced / Failed | Should work |
| 30 | **Sync now in Settings** | Manual trigger | Should work |

---

## Priority 6 — Web / PHC Side

| # | Feature | What it means | Status target |
|---|---------|---------------|---------------|
| 31 | **Doctor/PHC login** | Role-based access | Should work |
| 32 | **Referral inbox** | List tickets, Red first | Should work |
| 33 | **Ticket detail page** | Flag, note, evidence, patient | Should work |
| 34 | **Update status / notes** | Seen, in progress, closed | Should work |
| 35 | **Basic reports** | Counts by flag, pending | Nice |

---

## Priority 7 — App Shell & Usability

| # | Feature | What it means | Status target |
|---|---------|---------------|---------------|
| 36 | **Bottom navigation** | Home, Search, Center, Settings | Should work |
| 37 | **Center action button** | Mic / Talk entry point | Should work |
| 38 | **Settings page** | Language, sync, model status, versions | Should work |
| 39 | **App language switch** | EN / HI / MR | Should work |
| 40 | **Case history list** | Past assessments/tickets | Should work |

---

## Priority 8 — Later / Secondary

| # | Feature | When |
|---|---------|------|
| 41 | Medicine search | After core demo |
| 42 | Offline maps / navigation | After core demo |
| 43 | Full ABHA API + photo fetch | After approvals |
| 44 | Blockchain hash anchor | Optional advanced |
| 45 | LLM helper for notes | Optional, never final flag |

---

## What to Make Now (Clear Build Order)

### Sprint A — Offline core (highest)
1. Patient create/select  
2. Guided questions + vitals  
3. Human Gate  
4. Rule engine flag + referral note  
5. Local save  
6. Manual entry only (no voice dependency)

### Sprint B — Token
7. Issue ticket after flag  
8. QR + short code screen  
9. Store ticket locally  

### Sprint C — Identity polish
10. ABHA optional field + consent  
11. Patient confirm card  

### Sprint D — Sync + Web
12. Outbox push  
13. Web inbox + ticket detail  
14. Status update + pull back to app  

### Sprint E — Voice (parallel, not blocking)
15. Python proof of ASR  
16. Temporary HTTP transcribe for testing  
17. Native offline ONNX later  

---

## One-line summary

**Make first:** Offline triage + Human Gate + rule flag + referral note + local ticket.  

**Make next:** ABHA/patient confirm + sync + web inbox.  

**Make voice in parallel:** do not block the offline product on ASR.

---

## Locked product decisions

1. Clinical decision authority = **Rule engine only** (not LLM)
2. Human Gate is **mandatory**
3. Mobile is **offline-first**
4. Referral ticket is **offline-issuable**, then synced
5. ABHA is **optional**; no full Aadhaar storage
6. Voice is an **input helper**, not required for core demo
7. Web is system of record for **PHC workflow**, not for triage decision
