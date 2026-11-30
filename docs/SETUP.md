# VAANI — Setup & Development Guide

## 1. Prerequisites

### Backend
- **Python 3.11 or 3.12** (recommended; system Python 3.9 is too old for many modern AI packages)
- `pip` / `venv` (or `uv`)

### Frontend (Android-first)
- **Flutter SDK** (stable channel) & **Dart**
- **JDK 17** (required for Android Gradle builds)
- **Android Studio** + **Android SDK** (`adb`, `sdkmanager`, Build Tools, Platform API 34/35)
- Physical Android device (recommended for microphone & camera testing) or Android Emulator

---

## 2. Backend Setup

```bash
cd VAANI/backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
```

Run the development server:

```bash
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Verify the health endpoint:

```bash
curl http://127.0.0.1:8000/health
```

Run tests:

```bash
pytest
```

---

## 3. Frontend Setup

```bash
cd VAANI/frontend
flutter pub get
flutter analyze
flutter test
```

Run on a connected Android device:

```bash
flutter run
```

> **Note:** When testing on a physical Android phone over USB against your local FastAPI backend, run `adb reverse tcp:8000 tcp:8000` so the device can reach `http://127.0.0.1:8000`.

