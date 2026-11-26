# HackMate — V1 Personal Hackathon Manager

A Flutter + Supabase personal hackathon workspace. V1 includes email/password auth, private hackathon CRUD, editable AI-assisted extraction, task completion, resource links, notes, a dashboard, Android text-share entry, and local notification infrastructure.

> **Verification note:** this archive was generated in an environment without the Flutter or Dart SDK and without Supabase/Gemini credentials. The source and configuration are provided, but `flutter analyze`, `flutter test`, Android compilation, live authentication, AI calls, and push delivery could not be executed here. Run the verification commands below on your Windows development machine before using it with real data.

## 1. Requirements

- Flutter stable (Dart SDK version compatible with `pubspec.yaml`; use `flutter --version`).
- Android Studio + Android SDK, Android device/emulator, and JDK version required by your installed Flutter Android template.
- Supabase project.
- Gemini API key for extraction (optional; manual entry remains available).

The dependency constraints in `pubspec.yaml` are compatibility ranges, not a claim that every package is the newest release on the day you install. Resolve and commit `pubspec.lock` on your machine after checking package compatibility.

## 2. Create Supabase backend

1. Create a Supabase project and copy the Project URL and anon/public key from **Project Settings → API**.
2. Install Supabase CLI and authenticate: `supabase login`.
3. From this project root, link your project: `supabase link --project-ref YOUR_PROJECT_REF`.
4. Apply schema: `supabase db push` (or run `supabase/migrations/0001_initial_schema.sql` in the SQL Editor).
5. Confirm RLS is enabled on `profiles`, `hackathons`, `tasks`, `resources`, and `notes`. The migration installs owner-only policies and child-owner guards.
6. In Authentication → Providers, enable Email. Configure email confirmation/SMTP appropriate to your deployment.

The mobile app uses only the Supabase anon key. Never put the service-role key in Flutter or commit it to source control.

## 3. Configure AI extraction (optional)

1. Create a Gemini API key in Google AI Studio.
2. Set it as a Supabase Edge Function secret: `supabase secrets set GEMINI_API_KEY=YOUR_KEY`.
3. Deploy: `supabase functions deploy extract-hackathon`.
4. The function verifies the caller's Supabase access token, calls Gemini server-side, requests JSON schema output, and returns uncertain/missing values as empty fields. The UI requires the user to review and confirm before saving.
5. The source is currently passed as text/URL text; it does **not** crawl arbitrary event websites or parse uploaded PDFs. PDF upload and URL fetching are explicitly deferred rather than represented as implemented.

## 4. Run on Windows PowerShell

From the project folder. This archive contains the app sources and Android share-handler overrides; if your Flutter installation reports that the Android Gradle wrapper/platform scaffolding is missing, generate the platform scaffold once with `flutter create --platforms=android --org com.example --project-name hackmate .`, then re-apply the included `AndroidManifest.xml` and `MainActivity.kt` overrides (the Kotlin package is `com.example.hackmate`).

```powershell
flutter doctor
flutter pub get
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

For a release build:

```powershell
flutter build apk --release --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

Use a CI secret or local untracked launch configuration for values. Do not commit real credentials. The anon key is public by design, but database safety depends on RLS.

## 5. Android share intent

Android accepts `ACTION_SEND` with `text/plain` in `AndroidManifest.xml`. `MainActivity.kt` exposes the incoming text over `app.hackmate/share`. A native share bridge is included as a foundation; the current UI does not yet automatically route the received payload into the extraction form. Wire a `MethodChannel` listener in the Flutter app and test cold-start and warm-start sharing on a physical device before claiming end-to-end share support. iOS Share Extension is not implemented.

## 6. Notifications

Local notification initialization and scheduling service are included in `lib/core/notifications.dart`. Android 13+ permission is requested. The current V1 UI does not yet create/edit reminder schedules from task due dates; connect task create/update flows to `NotificationService.schedule` and `cancel`, then test exact/inexact alarm behavior on target Android versions. This project uses inexact scheduling to avoid requiring exact-alarm special access.

Remote FCM delivery is not enabled. For production push, add Firebase to Android/iOS, configure `firebase_options.dart` using FlutterFire CLI, register device tokens in a user-owned table, and send messages only from a trusted server/Edge Function. Never send FCM server credentials from the app.

## 7. Architecture

```mermaid
flowchart TD
  UI[Flutter presentation] --> State[Riverpod providers]
  State --> Repo[HackathonRepository]
  Repo --> SB[Supabase Auth + Postgres]
  UI --> Edge[Supabase Edge Function]
  Edge --> Gemini[Gemini API]
  UI --> Local[Local notifications]
  Android[Android ACTION_SEND] --> Native[MainActivity MethodChannel]
  Native --> UI
```

- `presentation/`: screens and user interactions.
- `application/`: Riverpod providers.
- `domain/`: typed entities.
- `data/`: Supabase repository.
- `core/`: configuration, theme, notifications.
- `supabase/migrations/`: PostgreSQL schema, indexes, RLS, triggers.
- `supabase/functions/`: authenticated server-side AI extraction.

## 8. Database ER diagram

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : has
  AUTH_USERS ||--o{ HACKATHONS : owns
  HACKATHONS ||--o{ TASKS : contains
  HACKATHONS ||--o{ RESOURCES : stores
  HACKATHONS ||--o{ NOTES : contains
  TASKS ||--o{ TASKS : parent_subtasks
  AUTH_USERS ||--o{ TASKS : owns
  AUTH_USERS ||--o{ RESOURCES : owns
  AUTH_USERS ||--o{ NOTES : owns
```

## 9. Test and verification checklist

```powershell
flutter analyze
flutter test
flutter run --dart-define=SUPABASE_URL=... --dart-define=SUPABASE_ANON_KEY=...
```

Manual acceptance checks:
- [ ] Sign up, confirm email (if enabled), sign in, sign out.
- [ ] User A cannot select/update/delete User B's hackathons or child rows (test with two accounts).
- [ ] Create, edit, archive/complete, abandon, and delete hackathons.
- [ ] Add, complete, and delete tasks; verify progress updates.
- [ ] Add and open resource links; save notes.
- [ ] Extract from a pasted event description; inspect missing/uncertain fields before save.
- [ ] Test Android share from Chrome/WhatsApp and verify payload routing after completing the Flutter bridge listener.
- [ ] Test notification permission and scheduled reminder on physical Android device.

## 10. Current V1 limitations (honest status)

- PDF upload/storage and PDF text extraction are not implemented.
- URL crawling/HTML extraction is not implemented; AI receives pasted text and optional source URL as provenance.
- AI extraction currently returns core event fields, rounds, criteria, links, and uncertainties, but the UI currently maps only core fields. Round/task auto-generation and field-level source citations need a follow-up implementation.
- Native Android share receiver exists, but Flutter-side payload routing into the add form remains to be completed and device-tested.
- iOS Share Extension is not implemented.
- Local notification scheduling service exists, but reminder CRUD/preferences and task-linked scheduling are not yet wired into screens.
- FCM remote push setup is documented, not configured.
- History is represented by `status` values (`active`, `completed`, `abandoned`); project links/achievement fields are not yet a dedicated history UI.
- Profile editing, account deletion, password reset UI, subtasks, full task edit UI, custom reminder schedules, and resource file uploads are not yet implemented.
- No production build/test result is asserted because this build environment has no Flutter/Dart SDK.

## 11. Before production

Add automated integration tests against a disposable Supabase project; complete the share bridge; implement PDF parsing and URL retrieval with SSRF protections; add source-span provenance and field confidence; wire reminder preferences and scheduling; configure Firebase; add rate limits/quotas to the Edge Function; add account deletion/data export; review privacy policy, retention, logging, and abuse controls; pin dependencies and commit `pubspec.lock`; run `flutter analyze`, unit/widget/integration tests, and release builds on CI.
