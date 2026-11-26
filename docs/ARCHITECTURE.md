# Architecture notes

## Client boundaries

The Flutter client owns presentation and user interactions. Riverpod exposes repositories and query state. `HackathonRepository` is the only application-facing data access layer for Postgres CRUD and Edge Function invocation. Models remain independent from widgets.

## Server boundaries

- `extract-hackathon` authenticates the caller, optionally retrieves a public HTTPS page through Tavily Extract, optionally retrieves an owner-scoped PDF from private Supabase Storage, and calls Gemini. It returns structured data for user review; it does not write a hackathon row.
- `search-events` authenticates the caller, validates the query, checks a private six-hour cache, consumes a per-user provider quota on cache misses, invokes the selected provider, normalizes/deduplicates results, and returns a page. It never creates a hackathon row.
- Flutter saves only after the user confirms the extraction review. Imported records are tagged `externally_discovered` and keep the original URL.

## Data ownership

All private records are associated with `auth.uid()` directly or through their parent hackathon. Existing RLS and child-owner triggers are retained. Storage object names begin with the authenticated user's UUID; bucket policies check that first path segment. Discovery cache and quota tables intentionally have no client-facing policies.

## Failure behavior

Provider failures, quota exhaustion, missing API secrets, URL extraction failure, and Gemini failures return errors that the client can surface. The Add screen retains manual text-entry fallback. No external result is silently upgraded to a verified event. Search is user-triggered, not a background task.

## Notifications

Task reminders are local-only and scheduled from task due dates. The local notification preference is device-scoped. Remote push and device-token storage are deferred until Firebase configuration is explicitly requested.
