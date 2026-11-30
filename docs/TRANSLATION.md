# VAANI — Hindi-English Translation Integration

## 1. Endpoint Contract

**`POST /api/translate`**

Request JSON:
```json
{
  "text": "नमस्ते, आप कैसे हैं?",
  "source_language": "hi",
  "target_language": "en"
}
```

Response JSON (`200 OK`):
```json
{
  "original_text": "नमस्ते, आप कैसे हैं?",
  "translated_text": "Hello, how are you?",
  "source_language": "hi",
  "target_language": "en",
  "provider": "bhashini"
}
```

Error responses:
- `422 Unprocessable Entity` — empty/whitespace text, unsupported language code, or `source_language == target_language`.
- `503 Service Unavailable` — missing BHASHINI credentials or missing IndicTrans2 dependencies/weights (never silently substitutes a fake translation).
- `504 Gateway Timeout` — upstream provider timeout.
- `502 Bad Gateway` — network error or invalid upstream response.

## 2. Provider Evaluation

### Option A: Government of India BHASHINI (ULCA)
- **Terms & Access:** Free for developers/researchers/startups upon registration at `https://bhashini.gov.in/ulca/user/register` and approval by DIBD (Digital India BHASHINI Division), subject to DPDP Act compliance and per-integrator key limits.
- **Pros:** Zero local GPU/RAM overhead; high-quality AI4Bharat / IIT models for Hindi and other Indian languages.
- **Missing to run live:** `BHASHINI_USER_ID`, `BHASHINI_ULCA_API_KEY`, and `BHASHINI_INFERENCE_API_KEY` in `backend/.env`.

### Option B: AI4Bharat IndicTrans2 (Local Open-Source)
- **License:** MIT License (commercial & open-source friendly).
- **Models:** `ai4bharat/indictrans2-en-indic-dist-200M` and `ai4bharat/indictrans2-indic-en-dist-200M`.
- **Pros:** Runs 100% offline with no API keys or quotas.
- **Missing to run live:** Python 3.10+ (current `.venv` uses system Python 3.9.6), `torch`, `transformers`, `IndicTransToolkit`, and downloaded Hugging Face model weights.

