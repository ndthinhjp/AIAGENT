#!/usr/bin/env bash
# Runs the JELLY DASH test suite headless. Usage: tools/run_tests.sh [filter]
# Requires GODOT env var (path to a Godot 4.3 binary) or `godot` on PATH.
set -uo pipefail
cd "$(dirname "$0")/.."
GODOT="${GODOT:-godot}"
"$GODOT" --headless --path . --import >/dev/null 2>&1
# Parse gate: a script with a parse error can hang --script runs, so check first.
fail=0
while IFS= read -r f; do
  out=$("$GODOT" --headless --path . --check-only --script "res://$f" 2>&1 | grep -E "Parse Error" || true)
  if [ -n "$out" ]; then echo "PARSE ERROR in $f:"; echo "$out"; fail=1; fi
done < <(find scripts tests tools -name '*.gd')
[ $fail -eq 0 ] || exit 1
echo "Parse gate: OK"
timeout 600 "$GODOT" --headless --path . --script res://tests/run_tests.gd -- "${1:-}" 2>&1 | grep -vE "^Godot Engine|^$|ObjectDB instances leaked|at: cleanup"
exit ${PIPESTATUS[0]}
