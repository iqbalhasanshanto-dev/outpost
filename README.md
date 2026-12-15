<div align="center">

<img src="app/assets/images/outpost_icon.png" alt="Outpost Logo" width="96" height="96" />

# Outpost (আউটপোস্ট)

**Offline-first Bangla & English clinical triage for low-connectivity communities.**

Tells patients how urgent their symptoms are and where to go next—with zero internet required—while queuing flagged cases for clinician review.

**`v3.6.1`** · **Android & Web** · **Flutter · Next.js 15 · FastAPI** · **100% On-Device Offline Triage**

[Download & Install](#download--install) · [Features](#key-features) · [Architecture](#system-architecture) · [Evaluation](#safety--evaluation) · [Quickstart](#getting-started)

</div>

> [!IMPORTANT]
> **Clinical Scope Notice:** Outpost is a **vignette-tested triage prototype, not a clinically validated diagnostic tool**. It **never diagnoses** medical conditions and **never prescribes or names medications** or dosages. Every output is strictly limited to urgency (`Emergency`, `See a clinician today`, or `Home care`), a plain-language reason grounded in WHO guidelines, and actionable next steps.

---

## Overview

Cloud-only symptom checkers break down where they are needed most: rural clinics and households with intermittent or absent mobile data. **Outpost** runs red-flag safety detection, WHO guideline retrieval, and nearest-facility routing **100% on-device**, then synchronizes flagged cases to clinicians via store-and-forward whenever connectivity returns.

### Key Features

- **100% Offline Triage Engine:** Executes deterministic danger-sign checks and full-text search across 28 bundled WHO guideline chunks (IMCI, MCPC, PEN, ETAT, Primary Care) directly in on-device SQLite (`Drift` + `FTS5`) with zero network calls.
- **Deterministic Safety First:** A 9-rule `RedFlagEngine` runs before any retrieval or language model and **cannot be overridden or downgraded**. Ambiguous or low-confidence inputs automatically escalate one urgency tier and flag the case for clinician review.
- **Bangla-First, Low-Literacy Design:** Full bilingual (`বাংলা` / `English`) interface with `Noto Sans Bengali` typography, icon-driven symptom selection, tailored adult/child/pregnancy intake flows, and on-device Bangla voice input (`speech_to_text` with seamless icon-picker fallback).
- **Offline Facility Routing:** Bundles OpenStreetMap health facility data (Manda Upazila) with Haversine distance sorting and offline map rendering (`flutter_map`), plus one-tap emergency dialing (`999`).
- **Store-and-Forward Clinician Loop:** Pending cases sync automatically via `WorkManager` or manually via **Sync Now**. Clinicians review prioritized queues in the web portal and **Confirm** or **Override** triage decisions with notes that sync back to the patient's device.

---

## Download & Install

### Android App (`v3.6.1`)
1. Open the **Releases** section of this repository and download **`app-release.apk`** from the latest release (`v3.6.1`).
2. Open the APK on your Android device (allow installation from unknown sources if prompted).
3. Launch **Outpost**—triage, WHO citations, and facility lookup work immediately in Airplane Mode.
4. *(Optional)* To connect to a local FastAPI backend on your Wi-Fi LAN, open **Settings** (gear icon in the top bar) and enter your server URL (e.g., `http://192.168.1.50:8000`).

---

## System Architecture

```mermaid
flowchart TB
    subgraph App["1. Flutter Android App (app/)"]
        A1["Bangla / English UI · Icon Picker · Voice Input"]
        A2["RedFlagEngine (9 deterministic WHO rules)"]
        A3["Drift SQLite + FTS5 (28 WHO guideline chunks)"]
        A4["flutter_map + Haversine (Offline OSM clinics)"]
        A1 --> A2 --> A3 --> A4
    end

    subgraph API["2. FastAPI Backend (backend/)"]
        B1["SQLite Store · Device & Clinician Auth"]
        B2["POST /sync · GET/PATCH /cases"]
        B3["POST /explain (FAISS RAG + non-downgrade guardrails)"]
        B4["POST /transcribe (Whisper Bangla STT API)"]
    end

    subgraph Web["3. Next.js 15 Web App & Clinician Portal (dashboard/)"]
        C1["Patient Web Triage App (/)"]
        C2["Clinician Login (/login) & Flagged Queue (/portal)"]
        C3["Case Review: Confirm / Override (/case) · Eval (/eval)"]
    end

    App -- "WorkManager + Sync Now (Store-and-Forward)" --> API
    API -- "REST API" --> Web
```

### Component Breakdown

| Directory | Stack | Responsibilities |
|---|---|---|
| [`app/`](app/) | **Flutter (Android)**, Riverpod, Drift SQLite (FTS5), `flutter_map`, `speech_to_text`, `WorkManager` | Offline-first patient triage app, 9-rule `RedFlagEngine`, on-device WHO FTS5 retrieval, offline clinic routing, local case history, and background/manual sync. |
| [`backend/`](backend/) | **FastAPI**, SQLite, FAISS (`faiss-cpu`), scikit-learn, Pydantic, Whisper/Gemini optional | Device-token `/sync` and clinician-authenticated `/cases` APIs with `reviewed_by` audit trails, guarded FAISS RAG `/explain` endpoint with Bangla fallback, and `/transcribe` audio API. |
| [`dashboard/`](dashboard/) | **Next.js 15**, React 19, TypeScript, Tailwind CSS v4, Cloudflare Workers (`wrangler`) | Bilingual patient web triage app (`/`) plus authenticated clinician review portal (`/login`, `/portal`, `/case`) and live evaluation dashboard (`/eval`). |
| [`eval/`](eval/) | Python, Dart, TypeScript | 60-vignette clinical triage evaluation suite verifying cross-platform parity across backend, web, and mobile engines. |

---

## Safety & Evaluation

Evaluated against [`eval/vignettes.json`](eval/vignettes.json) (**25 Emergency**, **20 See-a-Clinician-Today**, **15 Home Care**) with full parity verified across Python (`eval/run_eval.py`), TypeScript (`dashboard/scripts/eval_parity.ts`), and Dart (`app/test/vignette_eval_test.dart`):

| Metric | Result | Target |
|---|---|---|
| Total vignettes evaluated | **60** (25 Emergency / 20 Clinician Today / 15 Home Care) | ≥ 60 |
| Overall triage accuracy | **100.0%** (60/60) | ≥ 95% |
| Under-triage rate | **0.0%** (0/60 · Emergency misses: **0**) | 0% |
| Over-triage rate | **0.0%** (0/60) | Low / safe |
| Offline completion rate | **100.0%** (60/60) | 100% |
| Median triage execution time | **0.002 ms** (Python) · **0.29 ms** (Dart) | < 100 ms |
| Backend RAG medication leaks | **0** | 0 |
| Backend `/explain` Emergency downgrades | **0** | 0 |
| Automated Flutter test suite | **57/57 passing** | 100% |

> *Results reflect synthetic vignette testing (`eval/vignettes.json`) with deterministic fallback enabled, not clinical validation.*

---

## Project Structure

```text
Outpost/
├── app/                 # Flutter Android mobile app (Drift FTS5, RedFlagEngine, offline maps)
│   ├── assets/          # Bundled WHO guidelines JSON, OSM clinics JSON, app icons
│   ├── lib/             # Core theme, Drift DB, sync services, domain triage engine, UI screens
│   └── test/            # 57 unit, widget, sync, FTS5, Haversine, and 60-vignette tests
├── backend/             # FastAPI server (SQLite, FAISS RAG /explain, /sync, /cases, /transcribe)
│   ├── app/             # Routers, security/auth, RAG retriever & guardrails
│   └── tests/           # Security, RAG guardrail, and sync/case pytest suites
├── dashboard/           # Next.js 15 static-exported Patient Web App & Clinician Portal
│   ├── app/             # Routes: /, /login, /portal, /case, /eval
│   ├── components/      # Shared nav, triage badges, patient triage flow
│   └── wrangler.jsonc   # Cloudflare Workers static asset deployment config
└── eval/                # 60-vignette dataset, evaluation runner, and results summary
```

---

## Getting Started

### Prerequisites
- **Flutter SDK** (`Dart ^3.12.2`) & Android Studio / SDK
- **Python 3.11+**
- **Node.js 20+** & npm

### 1. FastAPI Backend (`backend/`)
```bash
cd backend
cp .env.example .env
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pytest -v
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```
*(Optional: set `LLM_API_KEY` or `WHISPER_API_KEY` in `.env`; without them, deterministic WHO fallback explanations run automatically.)*

### 2. Web App & Clinician Portal (`dashboard/`)
```bash
cd dashboard
cp .env.example .env.local
npm install
npm run build
npm run dev
```
- **Local URL:** `http://localhost:3000`
- **Demo Clinician Login:** `clinician@outpost.local` / `demo-clinician-password`
- **Deploy to Cloudflare Workers:**
  ```bash
  cd dashboard
  npm run build
  npx wrangler deploy
  ```

### 3. Flutter Android App (`app/`)
```bash
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```
To build a release APK:
```bash
cd app
flutter build apk --release
```

### 4. Run the 60-Vignette Evaluation Suite (`eval/`)
```bash
backend/.venv/bin/python eval/run_eval.py
cd app && flutter test test/vignette_eval_test.dart
```

---

## 3-Minute Demo Walkthrough

1. **Offline Triage in Airplane Mode (0:00–1:15)**
   - Enable **Airplane Mode** on the Android device or emulator.
   - Select **বাংলা** (or **English**), choose **My child (আমার শিশু)** → **Fever** → **1–2 days** → **Severe**, and check **"Child is unable to drink or breastfeed"**.
   - Observe the instant **Emergency** result, **WHO IMCI** citation, one-tap **Call emergency (999)** action, and local save in Drift (`pending` sync).
   - Tap **Find nearest clinic** to browse offline Haversine-sorted Manda Upazila clinics on `flutter_map`.
2. **Reconnect & Store-and-Forward Sync (1:15–2:00)**
   - Turn off **Airplane Mode**; the status banner switches to **Online • Ready to sync**.
   - Open **Case History** and tap **Sync Now** to upload pending cases to FastAPI.
3. **Clinician Review & Round-Trip Sync (2:00–3:00)**
   - Sign in at `http://localhost:3000/login` (`clinician@outpost.local` / `demo-clinician-password`).
   - Open the flagged case in `/portal`, add a **Clinician Note**, and click **Confirm Triage** or **Override Triage**.
   - Return to **Case History** on the phone and tap **Sync Now**—the clinician's decision badge and note appear directly on the patient's case card.
