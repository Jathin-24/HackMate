import { createClient } from 'https://esm.sh/@supabase/supabase-js@2.49.1';

const cors = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS',
};
const json = (body: unknown, status = 200) => new Response(JSON.stringify(body), {
  status, headers: { ...cors, 'Content-Type': 'application/json' },
});
type SearchItem = {
  title: string; url: string; content: string; score: number;
  published_date?: string | null; source_domain: string;
};
interface SearchProvider { search(query: string): Promise<SearchItem[]>; }
class TavilyProvider implements SearchProvider {
  constructor(private readonly key: string) {}
  async search(query: string): Promise<SearchItem[]> {
    const response = await fetch('https://api.tavily.com/search', {
      method: 'POST', headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ api_key: this.key, query, topic: 'general', search_depth: 'basic',
        max_results: 20, include_answer: false, include_raw_content: false }),
      signal: AbortSignal.timeout(18000),
    });
    if (!response.ok) throw new Error(`Search provider returned ${response.status}`);
    const data = await response.json();
    return (Array.isArray(data.results) ? data.results : []).map((r: Record<string, unknown>) => {
      const url = typeof r.url === 'string' ? r.url : '';
      let sourceDomain = '';
      try { sourceDomain = new URL(url).hostname; } catch { /* invalid result filtered below */ }
      return { title: String(r.title ?? '').slice(0, 240), url, content: String(r.content ?? '').slice(0, 5000),
        score: Number(r.score ?? 0), published_date: typeof r.published_date === 'string' ? r.published_date : null,
        source_domain: sourceDomain };
    }).filter((r: SearchItem) => r.title && r.source_domain && /^https?:\/\//i.test(r.url));
  }
}
const normalize = (v: string) => v.toLowerCase().trim().replace(/\s+/g, ' ');
const canonicalUrl = (raw: string) => {
  const url = new URL(raw); url.hash = '';
  for (const key of [...url.searchParams.keys()]) if (/^(utm_|fbclid$|gclid$|ref$)/i.test(key)) url.searchParams.delete(key);
  url.searchParams.sort();
  if (url.pathname.length > 1) url.pathname = url.pathname.replace(/\/$/, '');
  return url.toString();
};
const sha256 = async (value: string) => {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
  return [...new Uint8Array(digest)].map((b) => b.toString(16).padStart(2, '0')).join('');
};

Deno.serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') return json({ error: 'Method not allowed' }, 405);
  const authorization = req.headers.get('Authorization');
  if (!authorization?.startsWith('Bearer ')) return json({ error: 'Authentication required' }, 401);
  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const anonKey = Deno.env.get('SUPABASE_ANON_KEY');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !anonKey || !serviceKey) return json({ error: 'Search service is not configured' }, 503);
  const authClient = createClient(supabaseUrl, anonKey, { global: { headers: { Authorization: authorization } } });
  const { data: userData, error: authError } = await authClient.auth.getUser();
  if (authError || !userData.user) return json({ error: 'Invalid session' }, 401);

  let input: Record<string, unknown>;
  try { input = await req.json(); } catch { return json({ error: 'Invalid JSON body' }, 400); }
  const query = typeof input.query === 'string' ? input.query.trim().slice(0, 180) : '';
  const category = typeof input.category === 'string' ? input.category.trim().slice(0, 60) : '';
  const mode = typeof input.mode === 'string' ? input.mode : 'any';
  const location = typeof input.location === 'string' ? input.location.trim().slice(0, 80) : '';
  const eligibility = typeof input.eligibility === 'string' ? input.eligibility.trim().slice(0, 80) : '';
  const teamSize = typeof input.team_size === 'string' ? input.team_size.trim().slice(0, 40) : '';
  const technology = typeof input.technology === 'string' ? input.technology.trim().slice(0, 80) : '';
  const deadline = typeof input.deadline === 'string' ? input.deadline.trim().slice(0, 50) : '';
  const prize = typeof input.prize === 'string' ? input.prize.trim().slice(0, 50) : '';
  const page = Number.isInteger(input.page) ? Number(input.page) : 0;
  if (query.length < 2 || page < 0 || page > 4 || !['any', 'online', 'offline', 'hybrid'].includes(mode))
    return json({ error: 'Query, page, or event mode is invalid' }, 400);

  const terms = [query, 'hackathon', category, mode === 'any' ? '' : `${mode} event`, location, eligibility, teamSize, technology, deadline, prize].filter(Boolean);
  const finalQuery = terms.join(' ');
  const providerName = (Deno.env.get('DISCOVERY_SEARCH_PROVIDER') ?? 'tavily').toLowerCase();
  const cacheKey = await sha256(`${providerName}|${normalize(finalQuery)}`);
  if (providerName === 'tavily' && !Deno.env.get('TAVILY_API_KEY')) return json({ error: 'Tavily is not configured. Set TAVILY_API_KEY.' }, 503);
  if (providerName !== 'tavily') return json({ error: `Search provider '${providerName}' is not implemented. Configure 'tavily'.` }, 501);
  const admin = createClient(supabaseUrl, serviceKey, { auth: { persistSession: false } });
  const { data: cached } = await admin.from('discovery_cache').select('payload,expires_at')
    .eq('cache_key', cacheKey).maybeSingle();
  let items: SearchItem[];
  let cacheHit = false;
  if (cached && new Date(cached.expires_at).getTime() > Date.now()) {
    items = Array.isArray(cached.payload?.items) ? cached.payload.items as SearchItem[] : [];
    cacheHit = true;
  } else {
    const quota = await admin.rpc('consume_discovery_quota', { p_user_id: userData.user.id });
    if (quota.error) return json({ error: 'Could not validate search quota' }, 503);
    if (quota.data !== true) return json({ error: 'Search limit reached. Try again in 15 minutes.' }, 429);
    let provider: SearchProvider;
    const key = Deno.env.get('TAVILY_API_KEY')!;
    provider = new TavilyProvider(key);
    try { items = await provider.search(finalQuery); }
    catch (error) {
      console.error('Discovery provider failure', error instanceof Error ? error.message : 'unknown');
      return json({ error: 'Search is temporarily unavailable. Please retry.' }, 502);
    }
    // De-duplicate by canonical URL; keep only event/hackathon-relevant hits.
    const seen = new Set<string>();
    items = items.filter((item) => {
      let key: string; try { key = canonicalUrl(item.url); } catch { return false; }
      if (seen.has(key)) return false;
      seen.add(key);
      return /hackathon|hack fest|coding challenge|innovation challenge/i.test(`${item.title} ${item.content}`);
    });
    await admin.from('discovery_cache').upsert({ cache_key: cacheKey, provider: providerName,
      payload: { items }, expires_at: new Date(Date.now() + 6 * 60 * 60 * 1000).toISOString() });
  }
  const pageSize = 8;
  return json({ items: items.slice(page * pageSize, (page + 1) * pageSize), page,
    has_more: items.length > (page + 1) * pageSize, total_cached: items.length,
    cache_hit: cacheHit, verification_status: 'externally_discovered' });
});
