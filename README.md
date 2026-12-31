# GolfKit by Grassy

**Golf API and MCP server for developers and AI agents.** Course data, scorecards, GPS yardages, hole maps, lidar elevation, 3D greens, handicap math, tee times and AI swing analysis, with one API key over REST or MCP.

- **Website and docs:** <https://golfkit.dev>
- **MCP server (Streamable HTTP):** `https://api.golfkit.dev/mcp`
- **REST:** `POST https://api.golfkit.dev/v1/tools/{tool}`
- **OpenAPI:** <https://api.golfkit.dev/openapi.json>
- **For agents:** [llms.txt](https://golfkit.dev/llms.txt), [llms-full.txt](https://golfkit.dev/llms-full.txt), [agent setup skill](https://golfkit.dev/skill.md)
- **Pricing:** prepaid credits, billed per call, from $0.001 a call. Showing data live needs no subscription. To keep courses in your app (servers, offline, inside a release), the App Plan is $49 a month or $490 a year per app. Errors and empty results are refunded automatically (`charged: false`). [All prices](https://golfkit.dev/pricing), [billing and errors](https://golfkit.dev/docs#billing-errors)

This repository holds setup snippets and small examples. The GolfKit service itself is not open source.

## What's in it

70+ tools, priced per call (the three wind tools are coming soon):

| Group | Examples |
| --- | --- |
| Course search and info | `search_courses`, `get_course`, `get_course_profile`, `find_courses_by_architect` |
| Tee times | `search_tee_times`, `get_booking_options` |
| Tee sets and scorecards | `list_tees`, `get_tee_scorecard`, `get_tee_rating` |
| Handicap and scoring | `get_course_handicap`, `get_strokes_on_hole`, `score_hole` (World Handicap System) |
| Hole geometry | `list_holes`, `get_green_shape`, `get_fairway`, `get_bunkers`, `get_water` (GeoJSON) |
| Map images | `get_hole_map`, `get_course_map` |
| Per-shot GPS | `locate_golfer`, `get_green_distances`, `get_hazard_distances`, `get_layup` |
| Elevation and greens | `get_hole_elevation`, `get_plays_like`, `get_green_3d`, `get_green_slope`, `get_putt_read` |
| Swing analysis | `start_swing_analysis`, `get_swing_score`, `get_swing_findings`, `get_swing_coaching`, `start_shot_tracer` |
| Game data | `get_playable_hole`, `get_playable_course`, `bake_course` (height and surface grids; needs the [App Plan](https://golfkit.dev/pricing#plans)) |

Every tool, its inputs and its price: <https://golfkit.dev/tools>

**Coverage, counted December 8, 2026:**
- 30,000+ searchable courses in 99 countries
- 22,000+ with scorecards and Course Rating and Slope
- 18,000 with mapped holes (300,000 holes)
- 11,000+ with lidar elevation
- 11,000 with 3D green surveys

Hole data is mostly US. `list_holes` shows what each hole has.

## 1. Get a key

Sign in at <https://golfkit.dev/login?start=1> and create an API key (`gk_live_...`). Keep it in an environment variable, never in code:

```sh
export GOLFKIT_API_KEY="gk_live_..."
```

## 2. Connect an AI agent (MCP)

**Claude Code**

```sh
claude mcp add --transport http golfkit https://api.golfkit.dev/mcp --header "Authorization: Bearer $GOLFKIT_API_KEY"
```

**Cursor** (`.cursor/mcp.json`, also in [`mcp/cursor.json`](mcp/cursor.json))

```json
{
  "mcpServers": {
    "golfkit": {
      "url": "https://api.golfkit.dev/mcp",
      "headers": { "Authorization": "Bearer ${env:GOLFKIT_API_KEY}" }
    }
  }
}
```

**Codex** (`~/.codex/config.toml`, also in [`mcp/codex.toml`](mcp/codex.toml))

```toml
[mcp_servers.golfkit]
url = "https://api.golfkit.dev/mcp"
bearer_token_env_var = "GOLFKIT_API_KEY"
```

**VS Code** (`.vscode/mcp.json`, also in [`mcp/vscode.json`](mcp/vscode.json)). It asks for the key once and stores it securely:

```json
{
  "inputs": [
    { "type": "promptString", "id": "golfkit-key", "description": "GolfKit API key", "password": true }
  ],
  "servers": {
    "golfkit": {
      "type": "http",
      "url": "https://api.golfkit.dev/mcp",
      "headers": { "Authorization": "Bearer ${input:golfkit-key}" }
    }
  }
}
```

**Any other MCP client**

```
URL:       https://api.golfkit.dev/mcp
Transport: Streamable HTTP
Header:    Authorization: Bearer $GOLFKIT_API_KEY
```

A client that only speaks stdio can use a bridge:

```sh
npx -y mcp-remote https://api.golfkit.dev/mcp --header "Authorization: Bearer $GOLFKIT_API_KEY"
```

The MCP tool list includes each tool's price, so an agent can say what a call costs before it makes it.

## 3. Call it over REST

```sh
curl -X POST https://api.golfkit.dev/v1/tools/search_courses \
  -H "Authorization: Bearer $GOLFKIT_API_KEY" \
  -H "Content-Type: application/json" \
  -d '{"query":"Pebble Beach"}'
```

Every success returns `{ data, usage }`; `usage.costMicros` is what the call cost (1,000,000 micros = $1). Errors return `{ error: { code, message } }`.

Examples that search for a course and then read its tee sets:

- [`examples/curl.sh`](examples/curl.sh)
- [`examples/typescript/search-courses.ts`](examples/typescript/search-courses.ts) (Node 22.6+, tsx or Deno; no dependencies)
- [`examples/python/search_courses.py`](examples/python/search_courses.py) (Python 3.9+, standard library only)

Each example makes two calls, about $0.002 in total.

## Guides

- [Build a golf GPS app without mapping courses](https://golfkit.dev/build-a-golf-gps-app): find the course, detect the hole, get green and hazard yardages
- [Golf course API](https://golfkit.dev/golf-course-api) and [golf course database](https://golfkit.dev/golf-course-database): what each course record holds and what you may store
- [Golf MCP server](https://golfkit.dev/golf-mcp-server): use golf data in Claude Code, Cursor or Codex
- [Green and elevation API](https://golfkit.dev/golf-green-and-elevation-api): lidar elevation, plays-like distance, green slope and putt reads
- [Free golf APIs](https://golfkit.dev/free-golf-api) and [eight golf APIs compared](https://golfkit.dev/golf-api-comparison): when another option is the better pick

## Limits

60 calls a minute and 2,000 an hour per key. Errors, refunds and billing details: <https://golfkit.dev/docs#billing-errors>

## Terms and license

- **Show the credit:** every screen that shows GolfKit data must show "Data by GolfKit", linked to <https://golfkit.dev>. In a game, put it in a corner during play, or on each course's loading screen and in the main menu.
- Using the GolfKit API is governed by the [API terms](https://api.golfkit.dev/terms) and the [website terms](https://golfkit.dev/terms). See also the [privacy policy](https://golfkit.dev/privacy).
- The code and snippets in this repository are under the [MIT license](LICENSE). The license covers these examples only, not the API or its data.
- OpenStreetMap-derived geometry is under the ODbL 1.0. How Grassy derives it from OpenStreetMap, and the file of Grassy's alterations, are in [`osm/`](osm/) (ODbL 1.0, © OpenStreetMap contributors, not MIT).
- Questions or a security report: developers@grassy.golf. See [SECURITY.md](SECURITY.md).

Made by [Grassy](https://grassy.golf).
