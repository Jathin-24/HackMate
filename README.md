# HackMate — V1.5 Personal Hackathon Manager + Discovery

HackMate is a personal Flutter application for discovering public hackathons and managing an individual event workspace. It is not an organizer publishing platform and does not include teams, community features, or collaborative workspaces.

**Current version:** `1.5.0+2`
**Backend:** Supabase PostgreSQL, Auth, Storage, and Edge Functions
**AI:** Gemini (server-side)
**Discovery:** Tavily (server-side, configurable adapter)
**State:** Riverpod
**Local reminders:** `flutter_local_notifications`
**Remote FCM:** intentionally not configured in this milestone

> **Verification status:** The source archive was extended and committed feature-by-feature. This execution environment does not contain Flutter, Dart, Deno, or a connected Supabase/Firebase project. Consequently, Flutter dependency resolution, `flutter analyze`, `flutter test`, Android compilation, live Edge Function deployment, RLS integration tests, and device notification/share tests have **not** been run. TypeScript syntax transpilation and Git/ZIP integrity checks are performed where available. Do not treat this archive as a verified production release until the Windows verification checklist below passes.

## 1. Features

### Personal workspace

- Email/password Supabase authentication and secure Supabase session handling.
- Profile display-name editing and password-reset email request.
- Dashboard with active events, registration deadlines, progress, and quick navigation.
- Create, edit, complete, abandon, and delete personal hackathons.
- Overview, task, resource, and notes tabs.
- Tasks support descriptions, priority, due dates, round association, completion, editing, deletion, and subtasks.
- Local task reminders: configurable lead time, one overdue follow-up, enable/disable preference, and Android reboot rescheduling.
- Resource locker supports external URLs and private PDF uploads (up to 8 MB).
- Notes support create, edit, and delete.
- History screen for completed and abandoned hackathons, with project/demo URL and achievement details.

### Add and extract

- Manual event entry.
- Paste an event description or URL.
- Android `ACTION_SEND` URL/text handoff, including cold-start and warm-start payload routing while the Home screen is active.
- Private PDF source upload (up to 8 MB) and server-side Gemini PDF extraction.
- Public HTTPS page extraction through Tavily Extract when `TAVILY_API_KEY` is configured.
- Existing `extract-hackathon` Edge Function is reused by discovery import; there is no duplicate AI extraction implementation.
- Extracted fields are editable before save. The review screen displays AI-reported uncertainties and suggested tasks/resources. Round requirements can generate a checklist after the user confirms saving.
- Source URL, private PDF storage path, AI evidence excerpts, uncertainty list, and extraction timestamp are retained.
- Missing fields remain empty; the extraction prompt prohibits inventing dates, eligibility, prizes, or requirements.

### V1.5 Explore

- Explicit user-triggered search; no automatic provider calls on screen load.
- Popular searches and filters for category, online/offline/hybrid, location, eligibility, team size, technology/domain, deadline hint, and prize hint.
- Backend Tavily search, normalized result records, URL deduplication, cached results, pagination, validation, and per-user rate limiting.
- Result preview shows its source domain, snippet, and an external/unverified label.
- Import routes the source URL/snippet through the existing AI review workflow. Imported rows keep `verification_status=externally_discovered` and the original source URL.

## 2. Requirements

- Flutter 3.29+ stable (Dart SDK `>=3.7.0 <4.0.0`) (see `pubspec.yaml`).
- Android Studio, Android SDK, JDK/Gradle versions compatible with your installed Flutter stable channel.
- Supabase project and Supabase CLI.
- Gemini API key for AI extraction.
- Tavily API key for discovery and URL extraction.
- Android device or emulator for share-intent and local-notification testing.

The dependency constraints are listed in `pubspec.yaml`. This archive does not include a resolved `pubspec.lock`; run `flutter pub get` on the target machine, inspect the resolved versions, and commit the generated lockfile before release.

## 3. Configure Supabase

From the project root in PowerShell:

```powershell
supabase login
supabase link --project-ref YOUR_PROJECT_REF
supabase db push
```

Apply all migrations in order:

- `0001_initial_schema.sql` — private user data, profiles, tasks, resources, notes, RLS.
- `0002_discovery_engine.sql` — discovery metadata, private cache, and atomic per-user quota.
- `0003_sources_reminders.sql` — private PDF source bucket and task reminder lead time.
- `0004_extraction_metadata.sql` — AI evidence/uncertainty provenance.
- `0005_resource_files.sql` — private PDF resource storage path.
- `0006_ai_extraction_quota.sql` — 30 AI extraction calls per user per UTC day.
- `0007_task_parent_ownership.sql` — enforces same-owner/same-hackathon subtask parents.

Configure server-side secrets (never put these in Flutter or source control):

```powershell
supabase secrets set GEMINI_API_KEY=YOUR_GEMINI_KEY
supabase secrets set TAVILY_API_KEY=YOUR_TAVILY_KEY
supabase secrets set DISCOVERY_SEARCH_PROVIDER=tavily
```

Deploy the functions:

```powershell
supabase functions deploy extract-hackathon
supabase functions deploy search-events
```

Supabase supplies `SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY` to the Edge Function runtime. The service-role key is used only by trusted Edge Functions to read private PDF objects and manage server-only cache/quota tables. Never expose it to the mobile client.

In Supabase Authentication → Providers, enable Email and configure email confirmation/SMTP. The app uses only the Supabase anon/publishable key; row-level security is mandatory.

## 4. Android platform scaffold and run

The original archive contains the Android manifest and Kotlin share bridge but not the full Gradle wrapper/platform scaffold. If `android/settings.gradle`, `android/app/build.gradle`, or the Gradle wrapper is missing, generate the standard Flutter Android scaffold once:

```powershell
flutter create --platforms=android --org com.example --project-name hackmate .
```

Then re-apply/verify the project overrides in:

- `android/app/src/main/AndroidManifest.xml`
- `android/app/src/main/kotlin/com/example/hackmate/MainActivity.kt`

The manifest needs the `INTERNET`, `POST_NOTIFICATIONS`, and `RECEIVE_BOOT_COMPLETED` permissions, share intent filters, and local-notification receivers. Do not replace the Kotlin share bridge with the generated default `MainActivity`.

Install dependencies and run:

```powershell
flutter doctor -v
flutter pub get
flutter analyze
flutter test
flutter run --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

Release APK:

```powershell
flutter build apk --release --dart-define=SUPABASE_URL=https://YOUR_PROJECT.supabase.co --dart-define=SUPABASE_ANON_KEY=YOUR_SUPABASE_ANON_KEY
```

Use local launch configuration or CI secrets for environment values. Do not commit real credentials. The Supabase anon key is public by design; RLS protects the data.

## 5. Discovery configuration and behavior

See [`docs/DISCOVERY.md`](docs/DISCOVERY.md) for the complete request flow, cache key, quota, provider extension point, verification labels, and limitations.

Quick summary:

- Provider: `DISCOVERY_SEARCH_PROVIDER=tavily`.
- Tavily key: `TAVILY_API_KEY` Edge Function secret.
- Cache: six hours per normalized query/facet/provider combination.
- Rate limit: 10 provider cache misses per user per 15-minute window and 30 AI extractions per user per UTC day.
- Page size: eight; provider result cap: 20 per query.
- Search result status: always `externally_discovered`.
- No external listing is treated as organizer-verified.
- Filters are sent as search-query refinements. Since Tavily snippets are unstructured, a deadline/prize/eligibility facet is not a guaranteed structured predicate. Confirm those details on the organizer's source page and in the AI review form.

To add SerpApi later, implement another `SearchProvider` adapter in `supabase/functions/search-events/index.ts` and select it through the server-side provider environment variable. No provider secret should be sent by Flutter.

## 6. Android share intents

The native bridge accepts `ACTION_SEND` and `ACTION_SEND_MULTIPLE` text payloads and exposes the initial share plus subsequent warm-start events through `app.hackmate/share`. The Home screen routes shared URLs/text to the existing Add Hackathon screen. If the app is backgrounded on another screen, the share is queued until Home is mounted.

Test all of the following on a physical Android device:

1. Share a URL from Chrome while HackMate is closed.
2. Share a URL while HackMate is already on Home.
3. Share plain event text from another app.
4. Share while signed out; sign in and confirm the app still allows manual event entry.

**iOS sharing is not implemented.** A real iOS Share Extension and App Group handoff are required; this project does not claim iOS share-sheet support. See [`docs/IOS_SHARE_EXTENSION.md`](docs/IOS_SHARE_EXTENSION.md) for the planned native integration.

## 7. Local notifications and FCM

Local reminders are scheduled on the device for task due dates. Each task can select Off, 15 minutes, 30 minutes, 1 hour, 1 day, or 2 days before; an additional one-time overdue notification is scheduled for one hour after the due time. Preferences are stored locally. Android boot/package-replacement receivers are included for rescheduling.

Remote push is intentionally deferred until you finish development and configure Firebase. No Firebase project, device-token registration, FCM server credential, or push sender is included. See [`docs/FCM_SETUP.md`](docs/FCM_SETUP.md) for the secure implementation sequence when you are ready.

## 8. Architecture

```mermaid
flowchart TD
  UI[Flutter UI] --> State[Riverpod]
  State --> Repo[Repository]
  Repo --> DB[Supabase Postgres + RLS]
  UI --> SearchFn[search-events Edge Function]
  SearchFn --> Cache[Private discovery cache + quota]
  SearchFn --> Tavily[Tavily Search API]
  UI --> ExtractFn[extract-hackathon Edge Function]
  ExtractFn --> TavilyExtract[Tavily Extract API]
  ExtractFn --> Gemini[Gemini API]
  ExtractFn --> Storage[Private PDF source bucket]
  UI --> Local[Local notifications]
  Android[Android share intent] --> Channel[MethodChannel]
  Channel --> UI
```

- `lib/presentation/`: screens and widgets.
- `lib/application/`: Riverpod providers and discovery query state.
- `lib/domain/`: typed hackathon, task, resource, note, and discovery models.
- `lib/data/`: Supabase repository.
- `lib/core/`: configuration, theme, notifications, Android share bridge.
- `supabase/migrations/`: schema, RLS, storage policies, discovery cache/quota.
- `supabase/functions/extract-hackathon/`: authenticated Gemini extraction, URL extraction, PDF input.
- `supabase/functions/search-events/`: authenticated Tavily search and cache.

## 9. Database ER diagram

```mermaid
erDiagram
  AUTH_USERS ||--|| PROFILES : has
  AUTH_USERS ||--o{ HACKATHONS : owns
  HACKATHONS ||--o{ TASKS : contains
  HACKATHONS ||--o{ RESOURCES : stores
  HACKATHONS ||--o{ NOTES : contains
  TASKS ||--o{ TASKS : subtasks
  AUTH_USERS ||--o{ DISCOVERY_USAGE : consumes
  AUTH_USERS ||--o{ AI_EXTRACTION_USAGE : consumes
  DISCOVERY_CACHE }o--|| EXTERNAL_SEARCH_PROVIDER : cached_by
  DISCOVERY_CACHE {
    string cache_key PK
    string provider
    datetime expires_at
  }
  DISCOVERY_USAGE {
    uuid user_id FK
    datetime window_started_at
    int request_count
  }
  AI_EXTRACTION_USAGE {
    uuid user_id FK
    date usage_day
    int request_count
  }
  EXTERNAL_SEARCH_PROVIDER {
    string provider_name
  }
```

`discovery_cache`, `discovery_usage`, and `ai_extraction_usage` have RLS enabled and no client policies. They are accessed only by the trusted Edge Function service-role client. Public discovery results are not stored as user-owned platform events; importing creates a normal private `hackathons` row under the authenticated user.

## 10. Tests and release checklist

Automated Flutter tests:

```powershell
flutter analyze
flutter test
```

Manual acceptance:

- [ ] Sign up, email confirmation, sign in, password reset, sign out.
- [ ] Profile display-name update.
- [ ] User A cannot read/update/delete User B's private events, tasks, resources, or notes.
- [ ] Manual event create/edit/delete/complete/abandon.
- [ ] Extract from text, public HTTPS URL, and PDF; inspect evidence and uncertainties.
- [ ] Confirm extracted round tasks/resources are created only after user confirmation.
- [ ] Android cold-start and warm-start URL/text sharing.
- [ ] Task create/edit/delete, subtasks, round association, priority, due date, completion.
- [ ] Local reminder lead-time, overdue notification, disabled preferences, and reboot behavior.
- [ ] Resource URL and private PDF upload/open.
- [ ] Notes create/edit/delete.
- [ ] History project URL and achievement fields.
- [ ] Explore: search, filters, cache hit, pagination, quota error, provider failure, deduplication.
- [ ] Imported events remain `externally_discovered` and retain their original URL.
- [ ] RLS and storage isolation tests with two accounts.
- [ ] Release APK installation and smoke test on a physical Android phone.

## 11. Known limitations

- Flutter/Dart compilation and device testing have not been performed in the current environment.
- `pubspec.lock` must be generated and committed on a Flutter-enabled machine.
- The archive does not include the complete Android Gradle wrapper scaffold; generate it once with the command above if absent.
- iOS Share Extension is not implemented. iOS notification behavior still requires a real iOS build/device test.
- Remote FCM is deliberately not configured.
- Discovery uses Tavily only. SerpApi is an adapter extension point, not an implemented provider.
- Search returns up to 20 hits per query; pagination is over that cached result set, not deep web-index pagination.
- Category/location/eligibility/team-size/technology/deadline/prize filters refine the web query; they are not authoritative structured filters. Search snippets may be stale or incomplete.
- `organizer_verified` and `platform_published` are reserved statuses; no organizer verification or first-party event publishing workflow exists in V1.5.
- Public URL extraction depends on Tavily Extract and may fail for login-gated, blocked, or JavaScript-only event pages. Manual paste remains the fallback.
- PDF extraction is limited to 8 MB and depends on Gemini's PDF input support.
- Account deletion/data export, offline-first synchronization, full audit logs, and automated production Supabase integration tests remain future work.
