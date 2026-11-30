# VAANI — Product Requirements Document (PRD)

**App Name:** VAANI  
**Tagline:** Speak Freely. Connect Everywhere.  
**Target Platform:** Android-first (Flutter)

---

## 1. Vision & Purpose

VAANI is an audio-first multilingual communication assistant designed to help people bridge language barriers in everyday conversations and understand unfamiliar objects around them.

## 2. MVP Scope

### Primary Feature: Turn-Based Two-Way Spoken Translation
- **Initial Language Pair:** Hindi (`hi`) ↔ English (`en`).
- **Interaction Model:** Turn-based push-to-talk (not continuous simultaneous interpretation) to ensure clear speech capture, predictable turn-taking, and low accidental triggers.
- **Conversation Flow:**
  1. Person A holds the Hindi push-to-talk control and speaks in Hindi.
  2. VAANI converts speech to text (STT), translates it to English, and speaks the English translation aloud (TTS).
  3. Person B holds the English push-to-talk control and responds in English.
  4. VAANI converts speech to text, translates it to Hindi, and speaks the Hindi translation aloud.
- **Extensibility:** Language definitions are modular so additional Indian languages (e.g., Tamil, Telugu, Bengali, Marathi) can be added cleanly post-MVP.

### Secondary Feature: Camera-Based Object Recognition
- **Flow:**
  1. User captures an object photo using the phone camera.
  2. VAANI identifies the object and returns its common English name.
  3. VAANI looks up relevant regional names from a verified lexicon.
  4. VAANI speaks the common name and verified regional names aloud.
- **Accuracy & Anti-Hallucination Rule:**
  - Never invent or guess regional names when uncertain.
  - Clearly indicate in the UI when a regional name is unverified or unavailable.

## 3. Non-Functional Requirements

- **Free & Open-Source First:** Prefer open-source models and libraries; no paid APIs or subscriptions without explicit approval.
- **No Unnecessary Infrastructure:** Keep the MVP stateless without heavy database dependencies.
- **Android-First UX:** Large, accessible push-to-talk controls, clear visual transcripts, and reliable audio playback.

