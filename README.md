# VAANI — Speak Freely. Connect Everywhere.

**VAANI** is an independent, Android-first, audio-first multilingual communication assistant built with **Flutter** (frontend) and **Python / FastAPI** (backend), prioritizing free and open-source technologies.

---

## Features

1. **Two-Way Turn-Based Spoken Translation (Hindi ↔ English)**
   - Push-to-talk microphone capture for **Person A** and **Person B**.
   - On-device speech recognition (`speech_to_text`) for Hindi (`hi-IN`) and English (`en-IN`).
   - Backend translation via FastAPI (`POST /api/translate`) supporting **BHASHINI ULCA** or local **AI4Bharat IndicTrans2**.
   - Native Android Text-to-Speech (`flutter_tts`) with pre-playback voice checks, replay/stop controls, and playback-locked recording to prevent audio feedback loops.
   - Session conversation history, language swapping, and per-turn translation retry.
2. **Camera-Based Object Recognition (Secondary Feature — UI Shell)**
   - Dedicated `Identify Object` screen with verified/uncertain regional-name badge design.
   - *Note:* Camera preview, image labeling, and regional lexicon lookup are not yet wired.
3. **Settings & Diagnostics**
   - Default language preferences, auto-play toggle, speech rate slider, and configurable backend URL.
   - Live backend `/health` connectivity indicator on the Home screen.

---

## Technology Stack

- **Frontend:** Flutter (Dart), `speech_to_text`, `flutter_tts`, `permission_handler`, `http`.
- **Backend:** Python, FastAPI, Pydantic v2, `httpx`, `uvicorn`, `pytest`.
- **Translation Providers:** Government of India **BHASHINI ULCA** (free upon registration/approval) or **AI4Bharat IndicTrans2** (MIT open-source).

---

## Architecture

```text
VAANI/
├── README.md
├── docs/
│   ├── ARCHITECTURE.md
│   ├── PRD.md
│   ├── SETUP.md
│   └── TRANSLATION.md
├── backend/
│   ├── .env.example
│   ├── pyproject.toml
│   ├── requirements.txt
│   ├── app/
│   │   ├── main.py
│   │   ├── api/            # /health, /api/translate
│   │   ├── core/           # Environment-driven Settings
│   │   ├── models/         # Pydantic request/response schemas
│   │   └── services/
│   │       └── translation/# TranslationService, Bhashini, IndicTrans2
│   └── tests/              # pytest suite
└── frontend/
    ├── android/            # Android manifest & Gradle configuration
    ├── lib/
    │   ├── main.dart
    │   ├── models/         # LanguageSpec, ConversationTurn, ObjectResult
    │   ├── screens/        # Home, Conversation, ObjectRecognition, Settings
    │   ├── services/       # ApiClient, SpeechRecognitionService, TtsService, VaaniAppState
    │   ├── utils/          # Theme & constants
    │   └── widgets/        # PushToTalkButton, TranslationBubble, LanguagePairBar, TtsStatusBar
    └── test/               # Flutter unit & widget tests
```

---

## Setup Instructions

### Prerequisites
- **Backend:** Python 3.9+ for FastAPI + BHASHINI HTTP mode (**Python 3.10+** required if using local `IndicTrans2`).
- **Frontend (Android):** Flutter SDK, **JDK 17**, and **Android Studio / Android SDK** (`adb`, `sdkmanager`, Build Tools).
- **Android Device:** Physical Android phone (recommended for mic & TTS) with Hindi & English speech/TTS packs.

---

## How to Run the Backend

```bash
cd VAANI/backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

### API Configuration (`backend/.env`)

- **Option A — BHASHINI ULCA (requires free registration & DIBD approval):**
  ```env
  TRANSLATION_PROVIDER=bhashini
  BHASHINI_USER_ID=your_user_id
  BHASHINI_ULCA_API_KEY=your_ulca_api_key
  BHASHINI_INFERENCE_API_KEY=your_inference_api_key
  ```
- **Option B — Local IndicTrans2 (offline MIT open-source; requires Python 3.10+ & model weights):**
  ```env
  TRANSLATION_PROVIDER=indictrans2
  INDICTRANS2_DEVICE=cpu
  ```

Start the server:
```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Verify health:
```bash
curl http://127.0.0.1:8000/health
```

Run backend tests:
```bash
pytest -v
```

---

## How to Run the Frontend

```bash
cd VAANI/frontend
flutter pub get
flutter analyze
flutter test
flutter run
```

If testing on a physical Android device over USB against a local backend:
```bash
adb reverse tcp:8000 tcp:8000
```
Or update **VAANI Backend URL** in the app's **Settings** screen to your machine's LAN IP (e.g., `http://192.168.1.10:8000`).

---

## Android Build Instructions

Verify your Android toolchain first:
```bash
flutter doctor -v
```

Build a debug APK (for local/hackathon testing):
```bash
cd VAANI/frontend
flutter build apk --debug
```
The generated debug APK will be located at:
`VAANI/frontend/build/app/outputs/flutter-apk/app-debug.apk`

Install onto a connected Android device:
```bash
adb install build/app/outputs/flutter-apk/app-debug.apk
```

---

## Hackathon Demo Flow

1. Start the FastAPI backend (`uvicorn app.main:app --host 0.0.0.0 --port 8000`).
2. Open VAANI on Android and confirm **Backend: Connected** on the Home screen.
3. Tap **Start Conversation**.
   - **Demo A (Hindi → English):** Select `Person A (Hindi)`, hold/tap mic, speak a short Hindi sentence (e.g., *"नमस्ते, आप कैसे हैं?"*). VAANI recognizes Hindi, translates via `/api/translate`, displays both texts, and speaks English aloud.
   - **Demo B (English → Hindi):** Select `Person B (English)`, hold/tap mic, respond in English (e.g., *"I am fine, thank you."*). VAANI recognizes English, translates to Hindi, displays both, and speaks Hindi aloud.
4. **Demo C (Object Recognition):** Navigate to **Identify Object** from Home to show the UI shell and verified/uncertain regional name design (*currently not wired to camera/vision AI*).

---

## Current Limitations

- **Object Recognition AI not yet wired:** The `Identify Object` screen is currently a UI placeholder; camera preview, ML Kit/vision inference, and the verified regional lexicon are not implemented yet.
- **Translation requires credentials or local ML setup:** Without `BHASHINI_*` keys in `.env` (or `IndicTrans2` weights + Python 3.10+), `/api/translate` returns `503 Service Unavailable`.
- **Android hardware testing pending:** Automated tests use fake/mock drivers; live Android microphone, speaker TTS, and APK builds require JDK 17 + Android SDK on the build machine.
