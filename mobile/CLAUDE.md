# NAU Graduate Policy Assistant — Flutter app

Capstone project (solo). Flutter app where NAU graduate students ask academic-policy
questions and get answers cited to the official NAU Academic Catalog 2026-27 via a
RAG backend. NAU here is North American University in Stafford, Texas (na.edu),
not Northern Arizona University. The backend lives in ../backend (Python/FastAPI) and is developed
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
- lib/main.dart — MaterialApp using AppTheme.light/dark; themeMode from app_state.
  main() passes showSplash: true; PolicyApp defaults to false so tests skip the splash
- lib/app_state.dart — in-memory global state (no persistence): chatHistory
  (ChangeNotifier of HistoryEntry), profile (ValueNotifier<StudentProfile>), themeMode,
  auth (AuthService)
- lib/models/ — ask_response.dart (AskResponse, Citation + display label),
  chat_message.dart (user / assistant / error message, with retryQuestion)
- lib/services/api_client.dart — http client: ask() (30s timeout, UTF-8), health()
- lib/services/auth_service.dart — accounts on the backend: POST /auth/register, /auth/login,
  /auth/logout. The session token sits in ApiClient.token (memory only) and is sent with
  /ask, so the server saves each answer to the account. Log in loads GET /history into
  chatHistory; log out clears it and the profile. Program/degree are not on the server
  (kept per account for this run). Field checks shared with forms. Keep the public API
- lib/theme/ — app_theme.dart (AppColors + AppTextStyles ThemeExtensions, AppFonts,
  AppRadius, AppSpacing, ThemeData), motion.dart (Motion.of(context) durations + curve).
  Look: warm paper background, white cards with a hairline outline (cardBorder), NAU
  navy accent; Source Serif 4 for titles/headings/numbers, Inter for everything else.
  Fonts are bundled in assets/fonts (OFL, licenses registered in main.dart)
- lib/screens/
  - app_shell.dart — 3 tabs (Ask, History, About), crossfade Stack that keeps every tab
    mounted, Scaffold(extendBody: true) + GlassNavBar
  - chat_screen.dart — Ask tab: send/retry logic, error types, empty state, input bar
  - history_screen.dart — searchable history grouped by day + detail screen
  - about_screen.dart — banner, how answers work, Theme + Licenses rows, disclaimer.
    Server status (GET /health) shows only as a warning card when unreachable;
    rechecked each time the tab opens
  - profile_screen.dart — opened from the Ask app bar avatar. Signed out: invitation
    to create an account or log in. Signed in: details, activity, edit screen, email,
    log out
  - auth_screen.dart — create account / log in form (AuthMode), inline validation
- lib/widgets/
  - exchange_view.dart — renders a ChatMessage: question_heading / answer_card /
    refusal_card (NoticeCard) / error_card; used by Ask and History detail
  - answer_card.dart — with reveal: true (new answers on Ask only) the words fade in
    one after another, then the source rows; timing from Motion.reveal/stagger, capped
    so long answers don't take longer; the card keeps its final size from frame one
  - source_sheet.dart — bottom sheet with a citation's section, page, chunk id
  - glass_nav_bar.dart — floating icon-only "liquid glass" tab bar
  - splash_overlay.dart — launch splash: North American University shield + wordmark animate on AppColors.brand for
    Motion.splash, then fades into the app (logo holds still with reduce motion)
  - app_card, app_buttons (AppIconButton/TextButton/FilledButton/Segmented),
    pressable, fade_slide_in, settings_group, section_label, profile_avatar,
    app_text_field (filled field + error line, used by every form)
- assets/branding/ — North American University (Stafford, TX) shield + wordmark PNGs,
  rendered from the SVG logos on na.edu. Native launch screens (iOS
  LaunchScreen.storyboard, Android launch_background) use the same brand blue (#002D74) so there is no white flash before the splash
- test/app_test.dart — widget tests; backend faked with http.runWithClient + MockClient

## Conventions
- Packages: keep dependencies minimal (`http`, `cupertino_icons`). Ask before adding
  state management or other packages (e.g. shared_preferences for persistence).
- Answers are plain text (no markdown) — the backend prompt enforces this.
- Keep citations visible and traceable: every answer shows its [n] sources.
- Design system: no hardcoded colors, radii, durations or font sizes in screens/widgets.
  Use AppColors.of(context), AppTextStyles.of(context), AppRadius, AppSpacing and
  Motion.of(context) (durations are zero when reduce-motion is on).
- Every tappable element goes through Pressable (directly, AppCard(onTap), SettingsRow,
  or the App*Button widgets) — no raw Material buttons/InkWell/ListTile taps.
- The tab bar floats over content: scroll views with an explicit `padding` must add
  MediaQuery.paddingOf(context).bottom, or their last item hides under the bar.
- Tests: all tabs stay mounted, so scope finders (find.descendant of ChatScreen /
  GlassNavBar); tabs are found by tooltip since the bar has no visible labels.

## Not done yet
- The session token is not persisted: closing the app signs out (history is on the server)
- History and profile are lost when the app closes; persisting them needs a package
  (e.g. shared_preferences) — ask first
