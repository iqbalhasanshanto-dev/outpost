# Outpost (আউটপোস্ট)

**Offline-first Bangla clinical triage & clinician-in-the-loop escalation platform** built for the HealthSphere AI — CareAnywhere challenge.

> **Clinical Scope Notice:** Outpost is a **vignette-tested triage prototype, not a clinically validated diagnostic tool**. It never diagnoses diseases and never recommends medication names or dosages. It answers one urgent question: *"How urgent is this, and what should I do next?"*

---

## 1. Completed System Architecture

```
Flutter Android App (app/)
  Bangla/English UI · Noto Sans Bengali · Voice STT + Icon Picker
        │
        ▼
  1. Red-Flag Safety Engine (9 deterministic WHO danger signs — never overridden)
  2. SQLite FTS5 WHO Guideline Retrieval (28 IMCI / MCPC / PEN / ETAT / Primary Care chunks)
  3. Uncertainty Escalation ("Not sure" / unclear → escalates 1 tier + flags review)
        │
        ▼
  Drift SQLite (Cases, GuidelineChunks + FTS5, Facilities + Haversine, SyncQueueItems)
  flutter_map + bundled Manda Upazila OSM clinics (100% offline-capable)
        │
        │  Store-and-Forward Sync (connectivity_plus + WorkManager + Sync Now)
        ▼
FastAPI Server (backend/)
  POST /sync · GET/PATCH /cases · POST /explain (FAISS RAG + guardrails) · POST /transcribe (Whisper)
        │
        ▼
Next.js Clinician Portal (dashboard/)
  Clinician Login · Flagged Triage Queue · Case Detail (Confirm / Override + Note)
```

---

## 2. 45-Vignette Evaluation Results

Measured across `eval/vignettes.json` (15 Emergency across adult/child/pregnancy, 15 See-a-Clinician-Today including uncertainty escalation, 15 Home-Care) via `eval/run_eval.py` and `app/test/vignette_eval_test.dart`:

| Metric | Result | Target |
|---|---|---|
| Total vignettes evaluated | **45** (15 Emergency / 15 Clinician Today / 15 Home Care) | 40–50 |
| Overall triage accuracy | **100.0%** (45/45) | ≥ 95% |
| Under-triage rate | **0.0%** (0/45, Emergency misses: **0**) | 0% |
| Over-triage rate | **0.0%** (0/45) | Low / safe |
| Offline completion rate | **100.0%** (45/45) | 100% |
| Median triage execution time | **0.002 ms** | < 100 ms |
| Backend RAG medication leaks | **0** | 0 |
| Backend `/explain` Emergency downgrades | **0** | 0 |

*All results are from synthetic vignette testing (`eval/vignettes.json`), not clinical validation.*

---

## 3. Strict Safety Guardrails

- **Urgency, never diagnosis:** Outputs only `Emergency`, `See a clinician today`, or `Home care`.
- **Zero medications:** No drug names or doses in rules, offline WHO chunks, or online `/explain` output (enforced by regex guardrail).
- **Rule primacy:** `RedFlagEngine` executes first; neither FTS5 retrieval nor the online LLM can downgrade an `Emergency`.
- **Fail-safe uncertainty:** Empty symptoms, unclear input, or `"Yes, I am not sure"` escalates one level up and sets `needsReview = true`.
- **Grounded citations & disclaimers:** Every result screen displays its WHO guideline source/section, a safety disclaimer, and a **Call emergency (999)** button.

---

## 4. Repository Structure

```
outpost/
├── app/          # Flutter Android app (Drift + FTS5, Riverpod, flutter_map, speech_to_text)
├── backend/      # FastAPI server (SQLite, /sync, /cases, FAISS RAG /explain, Whisper /transcribe)
├── dashboard/    # Next.js 15 Clinician Portal (Login, Flagged Queue, Case Detail Confirm/Override)
├── data/         # Overpass API exporter (fetch_osm_clinics.py) -> app/assets/clinics/demo_clinics.json
├── eval/         # 45 clinical vignettes (vignettes.json), run_eval.py, results_summary.md
├── PRD.md
├── Architecture.md
├── rules.md
└── memory.md
```

---

## 5. Setup & Run Instructions

### A. FastAPI Backend (`backend/`)
```bash
cd backend
cp .env.example .env          # Optional: add LLM_API_KEY / WHISPER_API_KEY
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pytest -v                     # Runs 9/9 backend & RAG guardrail tests
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

### B. Next.js Clinician Portal (`dashboard/`)
```bash
cd dashboard
cp .env.example .env.local    # Default: NEXT_PUBLIC_API_URL=http://localhost:8000
npm install
npm run build
npm run dev                   # Opens at http://localhost:3000
```
- **Demo Clinician Login:** `clinician@outpost.local` / `demo-clinician-password`

### C. Flutter Android App (`app/`)
```bash
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```
- For a physical Android phone on the same Wi-Fi LAN, update the **Backend API URL** directly in the app's **Settings** screen (gear icon in the top bar).

### D. Vignette Evaluation Suite (`eval/`)
```bash
backend/.venv/bin/python eval/run_eval.py
cd app && flutter test test/vignette_eval_test.dart
```

---

## 6. 3-Minute Live Demo Loop

1. **Airplane Mode Triage (0:00–1:15):**
   - Enable Airplane Mode on the phone/emulator.
   - Select **বাংলা** (or **English**), tap **My child (আমার শিশু)**, select **Fever** (or use the voice button to see the offline picker fallback), choose **1–2 days**, **Severe**, and check **"Child is unable to drink or breastfeed"**.
   - **Observe:** Instant **Emergency** result, **WHO IMCI** citation, **Call emergency (999)** sheet, and auto-save to Drift (`syncStatus = pending`).
   - Tap **Find nearest clinic** to view `flutter_map` + Haversine-sorted Manda Upazila clinics/pharmacies offline.
2. **Reconnect & Sync Now (1:15–2:00):**
   - Disable Airplane Mode; the top banner switches to **Online • Ready to sync**.
   - Open **Case History** (history icon) and tap **Sync Now** to upload pending cases to FastAPI.
3. **Clinician Override & Round-Trip Sync (2:00–3:00):**
   - Sign in to the **Next.js Clinician Portal** (`http://localhost:3000/login`), open the flagged case from the **Flagged Triage Queue**, enter a **Clinician Note**, and click **Override Triage** (or **Confirm Triage**).
   - Return to the phone's **Case History** screen and tap **Sync Now** — the synced **Clinician Decision** badge and **Clinician Note** appear directly on the patient's case card.
