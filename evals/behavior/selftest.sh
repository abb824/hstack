#!/usr/bin/env bash
# Proves the behavior checkers without any model call: for each case, build the fixture,
# apply a hand-made good outcome (check must pass) and a bad one (check must fail).
# Free and deterministic; safe to run in CI.
set -uo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
tmp="$(mktemp -d "${TMPDIR:-/tmp}/hstack-selftest.XXXXXX")"
bad=0
for case_dir in "$here"/*/; do
  case="$(basename "$case_dir")"; [ "$case" = _lib ] && continue
  for outcome in pass fail; do
    dest="$tmp/$case-$outcome"; mkdir -p "$dest"
    if ! bash "$case_dir/setup.sh" "$dest" >"$dest/setup.log" 2>&1; then
      echo "$case: setup failed (see $dest/setup.log)"; bad=1; continue
    fi
    bash "$case_dir/simulate.sh" "$dest" "$outcome" >/dev/null 2>&1
    python3 "$case_dir/check.py" "$dest" >"$dest/check.log" 2>&1; rc=$?
    want=$([ "$outcome" = pass ] && echo 0 || echo 1)
    if [ "$rc" = "$want" ]; then echo "ok   $case / simulated $outcome -> exit $rc"
    else echo "FAIL $case / simulated $outcome -> exit $rc (want $want)"; sed 's/^/     /' "$dest/check.log"; bad=1; fi
  done
done
[ $bad -eq 0 ] && rm -rf "$tmp" || echo "kept $tmp"
exit $bad
