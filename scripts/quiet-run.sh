#!/usr/bin/env bash
# Runs a gate, test, typecheck or lint command and prints an agent-sized result:
# PASS/FAIL with exit code and time, the summary/count lines, and on failure the first
# failing lines. The full output is saved; read or grep the log only when you need more.
#
#   scripts/quiet-run.sh npm test
#   scripts/quiet-run.sh 'npm run -s typecheck && npm test --silent'   # one string = bash -c
#   QUIET_RUN_LINES=60 scripts/quiet-run.sh pytest -x
#
# Log: <state_dir>/logs/<timestamp>.log (state_dir from .hstack/policy.md, default
# .hstack/state), or $HSTACK_LOG_DIR. Exit code: the command's own.
set -u
[ $# -eq 0 ] && { echo "usage: quiet-run.sh <command…>" >&2; exit 64; }
root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
state=".hstack/state"
if [ -f "$root/.hstack/policy.md" ]; then
  s="$(sed -n 's/^state_dir:[[:space:]]*\([^[:space:]]*\).*/\1/p' "$root/.hstack/policy.md" | head -1)"
  [ -n "$s" ] && state="$s"
fi
case "$state" in /*) ;; *) state="$root/$state" ;; esac
logdir="${HSTACK_LOG_DIR:-$state/logs}"
mkdir -p "$logdir"
log="$logdir/$(date +%Y%m%d-%H%M%S)-$$.log"
max="${QUIET_RUN_LINES:-30}"

start=$(date +%s)
if [ $# -eq 1 ]; then
  bash -c "$1" >"$log" 2>&1; rc=$?
  shown="$1"
else
  "$@" >"$log" 2>&1; rc=$?
  shown="$*"
fi
secs=$(( $(date +%s) - start ))
[ $rc -eq 0 ] && verdict=PASS || verdict=FAIL
printf '%s (exit %s, %ss): %s\n' "$verdict" "$rc" "$secs" "$shown"

python3 - "$log" "$rc" "$max" <<'PYEOF'
import re, sys
path, rc, mx = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
ansi = re.compile(r"\x1b\[[0-9;?]*[A-Za-z]|\r")
lines = [ansi.sub("", l.rstrip("\n")) for l in open(path, encoding="utf-8", errors="replace")]
SUMMARY = re.compile(
    r"(\b\d+\s+(passed|failed|failing|passing|skipped|pending|todo|errors?|problems?|warnings?|xfailed|xpassed|deselected)\b"
    r"|^\s*(Tests?|Test Files|Test Suites|Snapshots)\s*:?\s+\d|test result:|^(ok|FAIL)\s+\S+\s+[\d.]+s"
    r"|Found \d+ errors?|✖ \d+ problems?|\bTests run:\s*\d|^Ran \d+ tests?|^(OK|FAILED)\b(\s*\(|$)"
    r"|^\s*\d+ examples?, \d+ failures?|BUILD (SUCCESS|FAILURE)|Executed \d+ of \d+)", re.I)
FAIL = re.compile(
    r"(\bFAIL(ED|URE)?\b|✗|✖|×|●|\bError\b|\berror(\[\w+\])?:|\bE\s{2,}|AssertionError|panic:|Traceback|"
    r"expected|Expected|Received|^\s*>\s+\d+\s*\||\bnot ok\b|--- FAIL|^\s*at .+:\d+:\d+\)?$|❯\s+\S+:\d+|\berror TS\d+)")
summ, seen = [], set()
for l in lines:
    s = l.strip()
    if s and SUMMARY.search(s) and s not in seen:
        seen.add(s); summ.append(s[:200])
for s in summ[-6:]:
    print("  " + s)
if rc != 0:
    hits = [l[:240] for l in lines if FAIL.search(l)]
    if not hits:
        hits = [l[:240] for l in lines[-mx:]]
        print(f"  (no failure pattern matched; last {len(hits)} lines)")
    else:
        print(f"  first failing lines ({min(len(hits), mx)} of {len(hits)} matches):")
    for l in hits[:mx]:
        print("  | " + l)
print(f"  log: {path} ({len(lines)} lines)")
PYEOF
exit $rc
