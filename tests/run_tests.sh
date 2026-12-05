#!/usr/bin/env bash
# Full check: unit/integration tests, then the bot plays all 7 levels end to end.
# Usage: tests/run_tests.sh [path-to-godot]   (or set GODOT)
set -u
cd "$(dirname "$0")/.."
GODOT="${1:-${GODOT:-godot}}"
NOISE='leaked|RID alloc|static string|PagedAlloc|Thread object|wait_to_finish|^ +at: |^$'

echo "== unit + integration tests"
"$GODOT" --headless --path . res://tests/test_runner.tscn 2>&1 | grep -Ev "$NOISE" | grep -v "Godot Engine"
unit=${PIPESTATUS[0]}

echo "== bot plays every level"
log=$("$GODOT" --headless --path . -- --level 1 --autoplay 2>&1)
echo "$log" | grep "finished"
errors=$(echo "$log" | grep -E "SCRIPT ERROR|^ERROR:" | grep -Ev "$NOISE")
wins=$(echo "$log" | grep -c "finished win=true")

status=0
[ "$unit" -ne 0 ] && { echo "FAIL: $unit unit test(s) failed"; status=1; }
[ -n "$errors" ] && { echo "FAIL: script errors during play:"; echo "$errors"; status=1; }
[ "$wins" -ne 7 ] && { echo "FAIL: bot won $wins of 7 levels"; status=1; }
[ $status -eq 0 ] && echo "ALL GREEN: tests pass, 7/7 levels won, no script errors"
exit $status
