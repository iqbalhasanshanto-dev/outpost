# Outpost (আউটপোস্ট) — HealthSphere AI: CareAnywhere

**Outpost is an offline-first Bangla and English clinical triage platform that tells patients how urgent their symptoms are and where to go next—with zero internet required—while queuing flagged cases for clinician review.**

> **Clinical Scope Notice:** Outpost is a **vignette-tested triage prototype, not a clinically validated diagnostic tool**. It **never diagnoses** conditions and **never prescribes or names medications** or dosages. Every result is strictly limited to urgency (`Emergency`, `See a clinician today`, or `Home care`), a plain-language reason grounded in WHO guidelines, and next-step guidance.

---

## Why It Matters

- **Rural Connectivity Gaps:** Cloud-only symptom checkers fail in low-connectivity areas. Outpost executes red-flag safety checks, WHO guideline retrieval, and nearest-facility routing 100% on-device, then syncs cases via store-and-forward when connectivity returns.
- **Bangla Low-Literacy Access:** Built Bangla-first (`Noto Sans Bengali`) with an icon-driven symptom picker, child/pregnancy/adult intake flows, and Bangla voice input (`speech_to_text` offline/Android with icon-picker fallback and online Whisper upgrade).
- **Preventing Unsafe Diagnostic Overreach:** Instead of open-ended LLM diagnosis, a deterministic 9-rule `RedFlagEngine` runs first and cannot be overridden or downgraded by retrieval or the online LLM. Unclear or low-confidence inputs automatically escalate one triage tier and flag the case for clinician review.

---

## System Architecture

```
┌─────────────────────────────────────────────────────────────────────────────┐
│ 1. Flutter Android App (app/)                                               │
│    Bangla/English UI · Icon Picker · speech_to_text Voice (picker fallback) │
│      ├─► RedFlagEngine (9 deterministic WHO danger-sign rules, runs first)  │
│      ├─► Drift SQLite + FTS5 (28 WHO IMCI/MCPC/PEN/ETAT/Primary Care chunks)│
│      └─► flutter_map + Haversine (offline Manda Upazila OSM clinics)        │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │ WorkManager + connectivity_plus + Sync Now
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ 2. FastAPI Backend (backend/)                                               │
│    SQLite · POST /sync · GET/PATCH /cases · POST /transcribe (Whisper)      │
│    POST /explain (FAISS RAG with medication & non-downgrade guardrails)     │
└──────────────────────────────────┬──────────────────────────────────────────┘
                                   │ REST API
                                   ▼
┌─────────────────────────────────────────────────────────────────────────────┐
│ 3. Next.js 15 Clinician Portal (dashboard/)                                 │
│    Clinician Login · Flagged Triage Queue · Case Detail (Confirm/Override)  │
└─────────────────────────────────────────────────────────────────────────────┘
```

| Component | Stack & Key Capabilities |
|---|---|
| **`app/`** | **Flutter (Android), Riverpod, Material 3, Noto Sans Bengali.** Local **Drift SQLite + FTS5** search over **28 WHO** IMCI, MCPC, PEN, ETAT, and Primary Care chunks; deterministic 9-rule **`RedFlagEngine`**; **`flutter_map`** + Haversine distance sorting over bundled OpenStreetMap clinics; **`speech_to_text`** Bangla voice input with icon-picker fallback; **`WorkManager`** background retry + manual **Sync Now** button. |
| **`backend/`** | **FastAPI + SQLite.** Device-token-authenticated store-and-forward **`/sync`** and clinician-authenticated **`/cases`** endpoints (with `reviewed_by` audit trail); **in-memory FAISS RAG `/explain`** endpoint constrained to retrieved WHO passages with medication-leak, diagnosis-claim, and non-downgrade guardrails plus pure Bangla fallback; **`POST /transcribe`** backend API endpoint (Whisper-backed Bangla speech-to-text, available as a server API for external/future audio integrations). |
| **`dashboard/`** | **Next.js 15 Clinician Portal.** Authenticated clinician **Login**, **Flagged Triage Queue** prioritizing Emergency and uncertain cases, and **Case Detail** view to **Confirm** or **Override** triage levels with a clinician note synced back to the patient's device. |

---

## 60-Vignette Evaluation Metrics

Evaluated on `eval/vignettes.json` (25 Emergency, 20 See-a-Clinician-Today, 15 Home Care) across Python (`eval/run_eval.py`), TypeScript (`dashboard/scripts/eval_parity.ts`), and Dart (`app/test/vignette_eval_test.dart`):

| Metric | Result | Target |
|---|---|---|
| Total vignettes evaluated | **60** (25 Emergency / 20 Clinician Today / 15 Home Care) | ≥ 60 |
| Overall triage accuracy | **100.0%** (60/60) | ≥ 95% |
| Under-triage rate | **0.0%** (0/60, Emergency misses: **0**) | 0% |
| Over-triage rate | **0.0%** (0/60) | Low / safe |
| Offline completion rate | **100.0%** (60/60) | 100% |
| Median triage execution time | **0.002 ms** | < 100 ms |
| Backend RAG medication leaks | **0** | 0 |
| Backend `/explain` Emergency downgrades | **0** | 0 |

> *Note: These metrics reflect synthetic vignette testing (`eval/vignettes.json`), not clinical validation.*

---

## Quickstart

### 1. FastAPI Backend (`backend/`)
```bash
cd backend
cp .env.example .env          # Optional: set LLM_API_KEY / WHISPER_API_KEY
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pytest -v
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### 2. Next.js 15 Clinician Portal (`dashboard/`)
```bash
cd dashboard
cp .env.example .env.local    # Default: NEXT_PUBLIC_API_URL=http://localhost:8000
npm install
npm run build
npm run dev                   # http://localhost:3000
```
- **Demo Clinician Login:** `clinician@outpost.local` / `demo-clinician-password`

### 3. Flutter Android App (`app/`)
```bash
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```
- **Physical Android Device on Wi-Fi LAN:** Open the **Settings** screen (gear icon in the top bar) and set **Backend API URL** to your machine's LAN IP (e.g., `http://192.168.1.50:8000`).

### 4. Evaluation Suite (`eval/`)
```bash
backend/.venv/bin/python eval/run_eval.py
cd app && flutter test test/vignette_eval_test.dart
```

---

## 3-Minute Live Demo Script

1. **Airplane Mode Triage (0:00–1:15)**
   - Turn on **Airplane Mode** on the Android phone/emulator.
   - Choose **বাংলা** (or **English**), tap **My child (আমার শিশু)**, select **Fever** (or tap the voice mic to demonstrate the offline picker fallback), pick **1–2 days**, **Severe**, and check **"Child is unable to drink or breastfeed"**.
   - **Observe:** Instant **Emergency** result, **WHO IMCI** citation, **Call emergency (999)** action, and local save in Drift (`pending` sync).
   - Tap **Find nearest clinic** to show the offline `flutter_map` + Haversine-sorted Manda Upazila clinics and pharmacies.
2. **Reconnect & Sync Now (1:15–2:00)**
   - Disable **Airplane Mode**; the status banner switches to **Online • Ready to sync**.
   - Open **Case History** and tap **Sync Now** to push the pending case to FastAPI.
3. **Clinician Override & Round-Trip Sync (2:00–3:00)**
   - Sign in to the **Next.js Clinician Portal** (`http://localhost:3000/login`) with `clinician@outpost.local` / `demo-clinician-password`.
   - Open the flagged case in the **Flagged Triage Queue**, enter a **Clinician Note**, and click **Override Triage** (or **Confirm Triage**).
   - Return to **Case History** on the phone and tap **Sync Now**—the updated **Clinician Decision** badge and **Clinician Note** appear directly on the patient's case card.
