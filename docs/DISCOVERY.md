# HackMate V1.5 — Discovery engine

## Runtime flow

1. The signed-in Flutter client invokes `search-events` with a required search phrase and optional category, event mode, location, eligibility, team size, technology, registration-deadline hint, prize hint, and zero-based page.
2. The Edge Function validates the Supabase bearer token with Supabase Auth. It rejects malformed/oversized inputs and page values outside 0–4.
3. A SHA-256 key over the normalized full search phrase is used for a six-hour shared cache. Cache reads/writes are performed only with the Edge Function service-role client; no authenticated client policy exists for cache or quota tables.
4. Cache misses consume an atomic per-user fixed-window quota (10 provider searches per 15 minutes) and call the configured provider adapter. The initial adapter is Tavily. Provider secrets remain Edge Function secrets.
5. Results are URL-deduplicated and filtered for hackathon relevance, then paginated at eight results per page. The client shows source domain and source snippet. It never renders an externally discovered listing as verified.
6. Preview/import hands the original URL and search snippet to the existing `extract-hackathon` function. The user reviews and confirms extracted fields in the existing Add Hackathon screen. Imported rows retain `source_url`, `imported_from_url`, `imported_at`, and `verification_status=externally_discovered`.

## Configure

```powershell
supabase db push
supabase secrets set TAVILY_API_KEY=YOUR_TAVILY_KEY
supabase secrets set DISCOVERY_SEARCH_PROVIDER=tavily
supabase functions deploy search-events
```

`SUPABASE_URL`, `SUPABASE_ANON_KEY`, and `SUPABASE_SERVICE_ROLE_KEY` are provided to Supabase Edge Functions by the Supabase runtime. AI extraction is separately limited to 30 calls per user per UTC day by migration `0006_ai_extraction_quota.sql`. Do not add the service-role key or Tavily key to Flutter `.env`, `--dart-define`, or source control.

## Search behavior and cost controls

- No discovery request runs on Explore screen load. A user must submit a query or tap a suggested search.
- The cache key includes all search facets; identical searches reuse results for six hours.
- A cache miss is limited to 10 Tavily requests per user per 15-minute window. Cached reads do not consume provider quota.
- The provider currently fetches at most 20 results and the API returns eight per page. Search engine indexing is not exhaustive and is not a guarantee that an event is open.
- Search filters are query refinements, not verified structured database predicates. The result snippet may omit eligibility, prizes, deadlines, or format. The import review flow must be used to extract and verify those details against the organizer's original page.
- Tavily failures and quota limits are surfaced as retryable UI errors. No fallback provider is silently substituted.

## Verification labels

- `platform_published`: only for first-party platform-owned publishing (not used by web search).
- `organizer_verified`: requires a future explicit verification workflow and evidence.
- `externally_discovered`: default for Tavily results and imported external listings.
- `awaiting_verification`: default for manually created events without verification evidence.

V1.5 does not implement an organizer identity or verification workflow. Never promote an external result to `organizer_verified` based only on a search result.

## Provider extension point

`SearchProvider` is a small adapter contract in `supabase/functions/search-events/index.ts`. To add SerpApi, implement another adapter that returns the same normalized `SearchItem[]` shape, validate its secret from Edge Function environment variables, and add an explicit provider selection branch. Do not pass provider credentials from Flutter.

## Known limitations

- Search results are public-web snippets, not a curated event database. Some may be stale, duplicate mirrors, expired, or unrelated despite relevance filtering.
- Structured event dates, prizes, and eligibility are not guaranteed at discovery time. They are populated only after the existing AI extraction/review workflow and remain user-confirmable.
- Search pagination slices a cached set of up to 20 Tavily hits; it is not deep pagination through the entire web index.
- Fuzzy cross-query deduplication is not attempted; only canonicalized exact URLs within one result set are deduplicated.
- FCM remote push is intentionally not configured in this milestone. It can be connected after the mobile and backend development is complete.
