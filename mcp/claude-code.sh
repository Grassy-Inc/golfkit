#!/usr/bin/env sh
# Add GolfKit to Claude Code. Needs GOLFKIT_API_KEY in the environment.
claude mcp add --transport http golfkit https://api.golfkit.dev/mcp --header "Authorization: Bearer $GOLFKIT_API_KEY"
