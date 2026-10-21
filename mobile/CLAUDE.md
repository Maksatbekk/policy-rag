# NAU Graduate Policy Assistant — Flutter app

Capstone project (solo). Flutter app where NAU graduate students ask academic-policy
questions and get answers cited to the official NAU Academic Catalog 2026-27 via a
RAG backend. The backend lives in ../backend (Python/FastAPI) and is developed
separately — do NOT modify backend code from here.

## Backend contract
- Local server: uvicorn on port 8000. iOS simulator: http://localhost:8000,
  Android emulator: http://10.0.2.2:8000 (see lib/services/api_client.dart).
- iOS Info.plist has NSAppTransportSecurity/NSAllowsLocalNetworking = true (needed for http).
- POST /ask  body: {"question": "<3-500 chars>"}
  200 response:
  {
    "answer": "plain text with [n] citation markers",
    "refused": false,
    "reason": null,              // or "low_retrieval_score" / "not_in_passages"
    "top_score": 0.70,
    "citations": [{"n": 4, "section": "5.1.5 Course Load", "pages": "61", "chunk_id": "..."}]
  }
- When refused=true, answer is a fixed "couldn't find this in the catalog" message.
- Calendar citations have long section names like
  "1 Graduate Academic Calendar — Fall 2026 (Aug 19 - Dec 4) — Fall 1 session (...)";
  Citation.label in lib/models/ask_response.dart shortens them for display.
- GET /health -> {"status": "ok"}

## Current structure
- lib/main.dart — MaterialApp, Material 3, seed color 0xFF1F3A68 (NAU navy)
- lib/models/ask_response.dart — AskResponse, Citation (+ display label)
- lib/services/api_client.dart — http client, 30s timeout, UTF-8 decoding
- lib/screens/chat_screen.dart — chat UI, suggestion chips, sources list, refusal style

## Conventions
- Packages: keep dependencies minimal (currently only `http`). Ask before adding state
  management or other packages.
- Answers are plain text (no markdown) — the backend prompt enforces this.
- Keep citations visible and traceable: every answer shows its [n] sources.

## Planned UI work (not done yet)
- Source viewer: tap a citation to see the section/page details
- Conversation history
- Better error states (server down vs. timeout)
