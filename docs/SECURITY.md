# Security notes

- Flutter receives only the Supabase anon key. Service-role and Gemini keys stay in Supabase secrets.
- All user data tables enable RLS. Policies restrict rows to `auth.uid()`; child insert/update triggers verify the parent hackathon owner.
- Edge Function requires a bearer token and calls `auth.getUser()` before invoking Gemini.
- Source text is capped at 30,000 characters. Avoid logging prompts, user text, auth headers, or API keys.
- Add rate limiting and per-user usage quotas before public release. Consider abuse controls and spend limits for Gemini.
- Validate outbound URLs before opening them; if URL fetching is added server-side, block private/link-local IP ranges and revalidate redirects to mitigate SSRF.
- Review RLS and test cross-account access with separate users before production.
