# VAANI — System Architecture

## 1. High-Level Overview

VAANI uses a decoupled client-server architecture with an optional on-device fallback path:

- **Frontend (`frontend/`):** Flutter Android-first app responsible for push-to-talk audio recording, audio playback, camera capture, conversation state, and backend/local service communication.
- **Backend (`backend/`):** Python FastAPI service exposing REST endpoints for speech translation, object identification, and health/language metadata.

## 2. Frontend Architecture (`frontend/lib/`)

```text
lib/
├── main.dart           # App bootstrap and theme setup
├── models/             # Immutable data models (LanguageSpec, TranslationTurn, ObjectResult)
├── screens/            # Top-level pages (Home/Translator, Camera Vision, Settings)
├── widgets/            # Reusable UI components (PushToTalkButton, TranscriptCard)
├── services/           # API client (health check, speech, vision) & audio/camera wrappers
└── utils/              # Constants, formatting, and validation helpers
```

## 3. Backend Architecture (`backend/app/`)

```text
app/
├── main.py             # FastAPI app factory, CORS middleware, router registration
├── core/
│   └── config.py       # Pydantic Settings loaded from .env
├── api/
│   └── health.py       # GET /health endpoint
├── models/
│   └── health.py       # Pydantic response schemas
└── services/           # Modular provider interfaces (STT, Translation, TTS, Vision, Lexicon)
```

## 4. Planned AI Pipelines (Post-Scaffold)

1. **Speech Translation Pipeline:**
   - Audio (16 kHz mono WAV) → Open-source STT (`faster-whisper` / `whisper.cpp`) → Open-source Translation (`IndicTrans2`) → Open-source TTS (`Piper TTS`).
2. **Object Recognition Pipeline:**
   - Compressed JPEG → Open-source Vision Classifier → Canonical English Label → Verified Regional Lexicon Lookup → TTS Readout.
   - Regional names are strictly sourced from verified lexicons; unverified/missing entries are flagged explicitly.

## 5. On-Device vs. Backend Boundary

- **On-Device:** Audio capture, playback, camera UI, and optional offline fallback (Android `SpeechRecognizer`, Google ML Kit Translation/Object Detection, Android `TextToSpeech`).
- **Backend:** Higher-accuracy open-source models (`faster-whisper` / `whisper.cpp`, `IndicTrans2`, `Piper TTS`) and centralized verified regional lexicon lookup.

