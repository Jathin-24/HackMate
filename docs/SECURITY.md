# Security notes

- Flutter receives only the Supabase anon/publishable key. Never ship `service_role`, Gemini, or Tavily credentials in the app.
- Edge Functions validate the Supabase bearer token before processing extraction or search requests.
- Discovery cache and quota tables, including AI extraction usage, have RLS enabled and no authenticated client policies. The Edge Function service role accesses them server-side only.
- Discovery input lengths, page range, and mode are validated. Provider search misses are rate-limited to 10 per user per 15-minute window; cached reads do not consume provider quota.
- Search results are untrusted external content. They are displayed as externally discovered, never organizer verified. User confirmation is required before import.
- URL extraction accepts public HTTPS URLs only and delegates retrieval to Tavily Extract; the client does not fetch arbitrary URLs. Login-gated and blocked pages may fail.
- PDF sources and resource files live in a private bucket, have an 8 MB upload limit, and are stored under `{auth.uid()}/...`. Storage policies enforce owner-scoped paths. The extraction Edge Function additionally checks the requested PDF path begins with the caller's UUID.
- PostgreSQL RLS protects hackathons, tasks, resources, notes, and profiles. Child-owner triggers prevent attaching a child record to another user's hackathon. The subtask guard also enforces same-owner and same-hackathon parent references.
- Local notification text is derived from task titles and remains on-device. No FCM token or remote push credential is used.
- Do not log user prompts, extracted personal content, or uploaded PDF bytes. Edge Function logs should contain only operational error categories/statuses.
- Before production, add AI extraction quotas, abuse monitoring, retention/deletion policy, signed URL audit, account deletion/data export, dependency lockfile, and independent security review.
