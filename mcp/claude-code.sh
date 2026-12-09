#!/usr/bin/env sh
# Add GolfKit to Claude Code. Needs GOLFKIT_API_KEY in the environment.
: "${GOLFKIT_API_KEY:?Set GOLFKIT_API_KEY (get a key at https://golfkit.dev/login?start=1)}"
claude mcp add --transport http golfkit https://api.golfkit.dev/mcp --header "Authorization: Bearer $GOLFKIT_API_KEY"
