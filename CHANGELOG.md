# Changelog

## 1.5.0+2 — Hackathon discovery and V1 completion pass

- Added authenticated Tavily web discovery with server-side provider selection, six-hour cache, URL deduplication, eight-item pagination, and a 10-request/15-minute per-user provider quota.
- Added Explore search, category/mode/location/eligibility/team size/technology/deadline/prize query facets, source preview, and explicit external/unverified import flow.
- Reused the existing Gemini extraction Edge Function for imported events.
- Added public HTTPS page extraction through Tavily Extract and private PDF upload/extraction through Gemini (8 MB cap).
- Preserved extraction evidence excerpts, uncertainty metadata, source URL, and private PDF path; generated round requirement checklists and source links after user confirmation.
- Added Android cold/warm share-intent routing for text and URLs.
- Added task edit/delete, subtasks, round labels, task reminder lead times, overdue notifications, and local notification preferences.
- Added private PDF resources, notes CRUD, profile settings, history, project/demo URLs, and achievement details.
- Added migrations `0002`–`0007`, including AI extraction quotas and same-owner subtask constraints, and updated setup/security documentation.
- FCM remote push intentionally deferred.

## 1.0.0 — Imported baseline

- Initial Flutter/Supabase personal hackathon manager source baseline.
