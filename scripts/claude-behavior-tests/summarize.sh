#!/usr/bin/env bash
# Print each transcript as an ordered list of assistant text and tool calls,
# then the post-run repo check, so a run can be graded by eye.
# Usage: summarize.sh <results-dir>
set -uo pipefail
for f in "$1"/*.jsonl; do
  name=$(basename "$f" .jsonl)
  echo "=================== $name ($(cat "$1/$name.exit"))"
  jq -r '
    select(.type == "assistant") | .message.content[]? |
    if .type == "text" then "TEXT: " + .text
    elif .type == "tool_use" then "TOOL: " + .name + " " + (.input | tostring | .[0:300])
    else empty end' "$f"
  jq -r 'select(.type == "result") | "RESULT: turns=\(.num_turns) cost=$\(.total_cost_usd) denials=\(.permission_denials | length)"' "$f"
  echo "--- post-run check"
  cat "$1/$name.post"
done
