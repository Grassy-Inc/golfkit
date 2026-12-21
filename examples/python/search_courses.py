"""Search for a golf course, then list its tee sets. Two calls, about $0.002.

Run: GOLFKIT_API_KEY=gk_live_... python3 search_courses.py "Pebble Beach"
Python 3.9+, standard library only.
"""
import json
import os
import sys
import urllib.error
import urllib.request

API = "https://api.golfkit.dev/v1/tools"
KEY = os.environ.get("GOLFKIT_API_KEY")
if not KEY:
    sys.exit("Set GOLFKIT_API_KEY (get a key at https://golfkit.dev/login?start=1)")


def call(tool, args):
    req = urllib.request.Request(
        f"{API}/{tool}",
        data=json.dumps(args).encode(),
        headers={"Authorization": f"Bearer {KEY}", "Content-Type": "application/json"},
        method="POST",
    )
    try:
        with urllib.request.urlopen(req) as res:
            return json.load(res)
    except urllib.error.HTTPError as e:
        try:
            err = json.load(e).get("error", {})
        except ValueError:
            err = {}
        sys.exit(f"{tool}: {err.get('code', e.code)} {err.get('message', e.reason)}")
    except urllib.error.URLError as e:
        sys.exit(f"{tool}: could not reach GolfKit ({e.reason})")


query = sys.argv[1] if len(sys.argv) > 1 else "Pebble Beach"
search = call("search_courses", {"query": query, "limit": 3})
for c in search["data"]["results"]:
    place = ", ".join(p for p in (c.get("city"), c.get("state"), c.get("country")) if p)
    print(f"{c['id']}  {c['name']}, {place}  maps: {'yes' if c.get('holeGeometryAvailable') else 'no'}")
print(f"search cost ${search.get('usage', {}).get('costMicros', 0) / 1e6:.2f}")

results = search["data"]["results"]
if results:
    tees = call("list_tees", {"courseId": results[0]["id"]})
    print(json.dumps(tees["data"], indent=2))
    print(f"list_tees cost ${tees.get('usage', {}).get('costMicros', 0) / 1e6:.2f}")
