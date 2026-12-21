// Search for a golf course, then list its tee sets. Two calls, about $0.002.
// Run with Node 22.6+ (`node --experimental-strip-types search-courses.ts "Pebble Beach"`), tsx or Deno. No dependencies.
const API = 'https://api.golfkit.dev/v1/tools';
const key = process.env.GOLFKIT_API_KEY;
if (!key) throw new Error('Set GOLFKIT_API_KEY (get a key at https://golfkit.dev/login?start=1)');

type Usage = { tool?: string; costMicros?: number; balanceMicros?: number };
type Course = { id: string; name: string | null; city: string | null; state: string | null; country: string | null; holeGeometryAvailable: boolean | null };

async function call<T>(tool: string, args: Record<string, unknown>): Promise<{ data: T; usage?: Usage }> {
  const res = await fetch(`${API}/${tool}`, {
    method: 'POST',
    headers: { Authorization: `Bearer ${key}`, 'Content-Type': 'application/json' },
    body: JSON.stringify(args),
  });
  const body = await res.json().catch(() => ({ error: { code: res.status, message: res.statusText } }));
  if (!res.ok || body.error) throw new Error(`${tool}: ${body.error?.code ?? res.status} ${body.error?.message ?? ''}`);
  return body;
}

const query = process.argv[2] ?? 'Pebble Beach';
const search = await call<{ results: Course[] }>('search_courses', { query, limit: 3 });
for (const c of search.data.results) console.log(`${c.id}  ${c.name}, ${[c.city, c.state, c.country].filter(Boolean).join(', ')}  maps: ${c.holeGeometryAvailable ? 'yes' : 'no'}`);
console.log(`search cost $${((search.usage?.costMicros ?? 0) / 1e6).toFixed(2)}`);

const first = search.data.results[0];
if (first) {
  const tees = await call<unknown>('list_tees', { courseId: first.id });
  console.log(JSON.stringify(tees.data, null, 2));
  console.log(`list_tees cost $${((tees.usage?.costMicros ?? 0) / 1e6).toFixed(2)}`);
}
