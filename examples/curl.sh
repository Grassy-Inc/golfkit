#!/usr/bin/env bash
# Search for a golf course, then list its tee sets. Two calls, about $0.002.
# Needs: GOLFKIT_API_KEY in the environment, curl and jq.
set -euo pipefail
: "${GOLFKIT_API_KEY:?Set GOLFKIT_API_KEY (get a key at https://golfkit.dev/login?start=1)}"

API=https://api.golfkit.dev/v1/tools
call() {
  curl -sS -X POST "$API/$1" \
    -H "Authorization: Bearer $GOLFKIT_API_KEY" \
    -H "Content-Type: application/json" \
    -d "$2"
}

QUERY="${1:-Pebble Beach}"
search=$(call search_courses "$(jq -n --arg q "$QUERY" '{query: $q, limit: 3}')")
echo "$search" | jq -e '.error == null' >/dev/null || { echo "$search" | jq .error >&2; exit 1; }
echo "$search" | jq '{results: [.data.results[]? | {id, name, city, state, country, holeGeometryAvailable}], usage}'

id=$(echo "$search" | jq -r '.data.results[0].id // empty')
[ -n "$id" ] || { echo "No course found."; exit 0; }

tees=$(call list_tees "$(jq -n --arg id "$id" '{courseId: $id}')")
echo "$tees" | jq -e '.error == null' >/dev/null || { echo "$tees" | jq .error >&2; exit 1; }
echo "$tees" | jq '{data, usage}'
