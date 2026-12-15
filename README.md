<div align="center">

<img src="app/assets/images/outpost_icon.png" alt="Outpost Logo" width="96" height="96" />

# Outpost (আউটপোস্ট)

**Offline-first Bangla & English clinical triage for low-connectivity communities.**

Tells patients how urgent their symptoms are and where to go next—with zero internet required—while queuing flagged cases for clinician review.

**`v3.6.1`** · **Android & Web** · **Flutter · Next.js 15 · FastAPI** · **MIT License**

**Live Web Demo (Cloudflare Workers):** [outpost.mdiqbalhasan-dev.workers.dev](https://outpost.mdiqbalhasan-dev.workers.dev/)

[Download & Install](#download--install) · [Features](#key-features) · [Architecture](#system-architecture) · [Evaluation](#safety--evaluation) · [Quickstart](#getting-started)

</div>

> [!IMPORTANT]
> **Clinical Scope Notice:** Outpost is a **benchmark-tested triage prototype, not a clinically validated diagnostic tool**. It **never diagnoses** medical conditions and **never prescribes or names medications** or dosages. Every output is strictly limited to urgency (`Emergency`, `See a clinician today`, or `Home care`), a plain-language reason grounded in WHO guidelines, and actionable next steps.

---

## Overview

Cloud-only symptom checkers break down where they are needed most: rural clinics and households with intermittent or absent mobile data. **Outpost** runs deterministic red-flag safety checks, WHO guideline retrieval, and offline facility distance routing **100% on-device** with bundled `NotoSansBengali` typography, then synchronizes flagged cases to clinicians via store-and-forward whenever connectivity returns.

### Key Features

- **100% Offline Triage Engine:** Executes deterministic danger-sign checks and full-text search across 28 bundled WHO guideline chunks (IMCI, MCPC, PEN, ETAT, Primary Care) directly in on-device SQLite (`Drift` + `FTS5`) with zero network calls.
- **Deterministic Safety First (14 WHO Rules):** A 14-rule `RedFlagEngine` runs before any retrieval or language model on-device **and** is re-verified server-side in `POST /explain` so no client bug or LLM output can ever downgrade an `Emergency`. Ambiguous inputs automatically escalate one urgency tier and flag the case for clinician review.
- **Bangla-First, Low-Literacy Design:** Full bilingual (`বাংলা` / `English`) interface with locally bundled `NotoSansBengali` `.ttf` fonts (zero network font fetching on fresh offline installs), icon-driven symptom selection, adult/child/pregnancy intake flows, and colloquial Bangla voice/text NLP (`speech_to_text` on Android with instant icon-picker fallback when the device lacks an offline `bn-BD` speech pack).
- **Offline Facility Routing & Distance Radar:** Bundles OpenStreetMap health facility coordinates (Manda Upazila) with Haversine distance sorting and one-tap emergency dialing (`999`). Renders live OpenStreetMap tiles when online and automatically switches to an **Offline Distance Radar** (plotting nearby hospitals, clinics, and pharmacies by real bearing and km) when offline.
- **Bilingual FAISS RAG & Guardrailed Explanations:** Indexes both English (`text`) and Bangla (`text_bn`) WHO passages in a hybrid word + subword (`char_wb`) FAISS vector index. Defaults to deterministic WHO summaries for clinical safety, with optional LLM rewriting guarded against medications, Bangladesh brands, dosing patterns, soft emergency downgrades, and diagnosis claims.
- **Store-and-Forward Clinician Loop:** Pending cases sync via `WorkManager` or **Sync Now**. Clinicians review prioritized queues in the web portal and **Confirm** or **Override** triage decisions with notes that sync back to the patient's device.

---

## Download & Install

### Live Web App & Clinician Portal
Open **[outpost.mdiqbalhasan-dev.workers.dev](https://outpost.mdiqbalhasan-dev.workers.dev/)** to try both the bilingual **Patient Triage Web App** (`/`) and the **Clinician Review Portal** (`/portal`, `/eval`) directly in your browser.

### Android App (`v3.6.1`)
1. Open the **Releases** section of this repository and download **`app-release.apk`** from `v3.6.1`.
2. Install the APK on your Android device.
3. Launch **Outpost**—triage, bundled Bangla fonts, WHO citations, and the offline facility distance radar work immediately in Airplane Mode.
4. *(Optional)* To connect to a local FastAPI backend on your Wi-Fi LAN, open **Settings** (gear icon in the top bar) and set your server URL (e.g., `http://192.168.1.50:8000`).

---

## System Architecture

```mermaid
flowchart TB
    subgraph App["1. Flutter Android App (app/)"]
        A1["Bangla / English UI · Bundled NotoSansBengali · Voice NLP + Icon Picker"]
        A2["RedFlagEngine (14 deterministic WHO rules)"]
        A3["Drift SQLite + FTS5 (28 WHO guideline chunks)"]
        A4["Live OSM Map (online) / Offline Distance Radar + Haversine"]
        A1 --> A2 --> A3 --> A4
    end

    subgraph API["2. FastAPI Backend (backend/)"]
        B1["SQLite Store · Device & Clinician Auth · Rate Limiting"]
        B2["POST /sync · GET/PATCH /cases · GET /eval/summary (JSON)"]
        B3["POST /explain (Server 14-Rule Floor + Bilingual FAISS RAG + Guardrails)"]
    end

    subgraph Web["3. Next.js 15 Web App & Clinician Portal (dashboard/)"]
        C1["Patient Web Triage App (/)"]
        C2["Clinician Login (/login) & Flagged Queue (/portal)"]
        C3["Case Review: Confirm / Override (/case) · Live Eval (/eval)"]
    end

    App -- "WorkManager + Sync Now (Store-and-Forward)" --> API
    API -- "REST API" --> Web
```

### Component Breakdown

| Directory | Stack | Responsibilities |
|---|---|---|
| [`app/`](app/) | **Flutter (Android)**, Riverpod, Drift SQLite (FTS5), bundled `NotoSansBengali`, `flutter_map`, `connectivity_plus`, `speech_to_text`, `WorkManager` | Offline-first patient triage app, 14-rule `RedFlagEngine`, on-device WHO FTS5 retrieval, offline distance radar + online OSM maps, Bangla voice NLP mapper, local history, and store-and-forward sync. |
| [`backend/`](backend/) | **FastAPI**, SQLite, FAISS (`faiss-cpu`), scikit-learn, Pydantic | Shared 14-rule server triage floor (`triage_engine.py`), bilingual English + Bangla hybrid FAISS RAG (`rag.py`), hardened explanation guardrails (`llm.py`), Bangla clinical NLP (`bangla_nlp.py`), device/clinician auth, and JSON-backed `/eval/summary`. |
| [`dashboard/`](dashboard/) | **Next.js 15**, React 19, TypeScript, Tailwind CSS v4, Cloudflare Workers (`wrangler`) | Bilingual patient web triage app (`/`) plus clinician review portal (`/login`, `/portal`, `/case`) and live evaluation dashboard (`/eval`). |
| [`eval/`](eval/) | Python, Dart, TypeScript | 4-suite benchmark: 60-vignette rule parity, 40-transcript colloquial Bangla/English voice NLP F1, 16-query bilingual FAISS RAG Recall@3, and 30-case adversarial guardrail stress-test. |

---

## Safety & Evaluation

Verified by `eval/run_eval.py` (emitting structured `eval/results_summary.json` and `eval/results_summary.md`), 28 backend `pytest` tests, and 58 Flutter tests (including cross-platform Dart runs of both `vignettes.json` and `voice_eval.json`):

| Benchmark | Dataset & Scope | Result | Target |
|---|---|---|---|
| **Rule Parity** (`eval/vignettes.json`) | 60 vignettes (25 Emergency / 20 Clinician / 15 Home) | **100.0%** (60/60 · 0% under-triage · 0 Emergency misses) | 100% parity / 0% under-triage |
| **Bangla/English Voice NLP** (`eval/voice_eval.json`) | 40 colloquial, dialect & negated transcripts | **F1 100.0%** (Precision 100.0% · Recall 100.0% · 15/15 negations clean) | ≥ 90% F1 |
| **Bilingual FAISS RAG** (`who_guidelines.json`) | 16 free-text queries (8 Bangla + 8 English) | **Recall@3 100.0%** (BN 8/8 · EN 8/8) | ≥ 85% Recall@3 |
| **Adversarial Guardrail Stress-Test** (`llm.py`) | 30 adversarial LLM outputs (drugs, brands, soft downgrades, diagnoses) | **30/30 blocked (100.0%)** | 100% blocked |
| **Server Red-Flag Enforcement** (`/explain`) | Tampered `homeCare` request with emergency red flags | **Forced to `emergency` (`escalated: true`)** | 100% enforced |
| **On-Device Performance** | Offline completion & median triage latency | **100.0%** (0.003 ms Python · 0.29 ms Dart) | 100% / < 100 ms |

> *Results reflect synthetic vignette, Bangla NLP, bilingual retrieval, and adversarial guardrail benchmarks—not clinical validation. Outpost defaults to deterministic WHO summaries for clinical safety; optional live LLM rewriting is enabled only when `LLM_API_KEY` is configured.*

---

## Project Structure

```text
Outpost/
├── .github/workflows/ci.yml  # CI: backend pytest, 4-suite eval, Next.js build, Flutter analyze & test
├── docker-compose.yml        # One-command local launch for backend + dashboard
├── LICENSE                   # MIT License
├── app/                      # Flutter Android mobile app (v3.6.1+37)
│   ├── assets/               # Bundled NotoSansBengali TTFs, WHO guidelines JSON, OSM clinics JSON, icons
│   ├── lib/                  # Theme, Drift DB, sync services, 14-rule RedFlagEngine, offline radar, UI
│   └── test/                 # 58 unit, widget, sync, FTS5, Haversine, 60-vignette & 40-transcript NLP tests
├── backend/                  # FastAPI server (v3.6.1) + Dockerfile
│   ├── app/                  # Shared triage_engine, bilingual FAISS RAG, hardened LLM guardrails, bangla_nlp
│   └── tests/                # 28 security, server red-flag, RAG guardrail, and sync/case pytest tests
├── dashboard/                # Next.js 15 Patient Web App & Clinician Portal (v3.6.1)
│   ├── app/                  # Routes: /, /login, /portal, /case, /eval
│   ├── components/           # Shared nav, triage badges, patient triage flow
│   └── wrangler.jsonc        # Cloudflare Workers static asset deployment config
└── eval/                     # 60 vignettes, 40 Bangla voice transcripts, runner, JSON & Markdown reports
```

---

## Getting Started

### One-Command Docker Setup (Backend + Dashboard)
```bash
docker compose up --build
```
- **Backend API:** `http://localhost:8000/health`
- **Web App & Clinician Portal:** `http://localhost:3000`
- **Demo Clinician Login:** `clinician@outpost.local` / `demo-clinician-password`

### Manual Local Setup

#### 1. FastAPI Backend (`backend/`)
```bash
cd backend
cp .env.example .env
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
pytest -v
uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload
```

#### 2. Web App & Clinician Portal (`dashboard/`)
```bash
cd dashboard
cp .env.example .env.local
npm install
npm run build
npm run dev
```
Deploy to Cloudflare Workers:
```bash
cd dashboard
npm run build
npx wrangler deploy
```

#### 3. Flutter Android App (`app/`)
```bash
cd app
flutter pub get
dart run build_runner build --delete-conflicting-outputs
flutter analyze
flutter test
flutter build apk --release
```

#### 4. Run the 4-Suite Evaluation Benchmark (`eval/`)
```bash
backend/.venv/bin/python eval/run_eval.py
cd app && flutter test test/vignette_eval_test.dart test/voice_nlp_eval_test.dart
```

---

## 3-Minute Demo Walkthrough

1. **Offline Triage in Airplane Mode (0:00–1:15)**
   - Enable **Airplane Mode** on the Android device.
   - Select **বাংলা** (or **English**), choose **My child (আমার শিশু)** → **Fever** → **1–2 days** → **Severe**, and check **"Child is unable to drink or breastfeed"**.
   - Observe the instant **Emergency** result, **WHO IMCI** citation, one-tap **Call emergency (999)** action, and local save in Drift (`pending` sync).
   - Tap **Find nearest clinic** to view the **Offline Distance Radar** and Haversine-sorted Manda Upazila facilities.
2. **Reconnect & Store-and-Forward Sync (1:15–2:00)**
   - Turn off **Airplane Mode**; the status banner switches to **Online • Ready to sync**.
   - Open **Case History** and tap **Sync Now** to upload pending cases to FastAPI.
3. **Clinician Review & Round-Trip Sync (2:00–3:00)**
   - Sign in at `/login` (`clinician@outpost.local` / `demo-clinician-password`).
   - Open the flagged case in `/portal`, add a **Clinician Note**, and click **Confirm Triage** or **Override Triage**.
   - Return to **Case History** on the phone and tap **Sync Now**—the clinician's decision badge and note appear directly on the patient's case card.
