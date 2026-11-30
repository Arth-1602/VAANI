# VAANI — Speak Freely. Connect Everywhere.

VAANI is an independent, Android-first, audio-first multilingual communication assistant built with **Flutter** (frontend) and **Python / FastAPI** (backend), prioritizing free and open-source technologies.

## Project Structure

```text
VAANI/
├── frontend/       # Flutter Android-first mobile application
├── backend/        # Python FastAPI service (modular AI & API layer)
├── docs/           # Product, Architecture, and Setup documentation
└── README.md
```

## Documentation

- [Product Requirements (PRD)](docs/PRD.md)
- [System Architecture](docs/ARCHITECTURE.md)
- [Development Setup Guide](docs/SETUP.md)

## Quick Start

### 1. Backend (FastAPI)

```bash
cd backend
python3 -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt
cp .env.example .env
uvicorn app.main:app --reload --host 0.0.0.0 --port 8000
```

Verify the health endpoint:

```bash
curl http://127.0.0.1:8000/health
```

Run backend tests:

```bash
cd backend
pytest
```

### 2. Frontend (Flutter — Android-first)

```bash
cd frontend
flutter pub get
flutter run
```
