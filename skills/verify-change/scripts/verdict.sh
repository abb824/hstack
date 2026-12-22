#!/usr/bin/env bash
# Bind a verify-change verdict to an exact patch, and check later whether it still holds.
#
#   verdict.sh pin    <base_ref> <head_ref>
#   verdict.sh record <id> <PASS|PASS+NOTES|FAIL> <base_ref> <head_ref> <verifier> [notes_file]
#   verdict.sh check  <id> <base_ref> <head_ref>
#   verdict.sh flaky  <test> <head_ref>     (a test that failed, then passed on its one rerun)
#
# <id> is the PR number or the stage name. Verdicts live in
# ${HSTACK_STATE_DIR:-.hstack/state}/verdicts/<id>.json; flaky passes are appended to
# ${HSTACK_STATE_DIR:-.hstack/state}/flaky.tsv (test, sha, date), one row per flaky pass.
# The patch-id is `git patch-id --stable` of merge-base(base, head)..head.
#
# check exit codes:
#   0  valid: same head SHA as the verdict
#   2  same patch-id on a new head (rebase): re-run gate_cmd at the new head; re-run the
#      scenarios too if the printed files changed on the base since the verdict
#   1  void: patch changed, no verdict, or the verdict was FAIL
set -euo pipefail

state="${HSTACK_STATE_DIR:-.hstack/state}"
dir="$state/verdicts"

pin() { # <base_ref> <head_ref> -> "head merge_base patch_id"
  local head mb pid
  head="$(git rev-parse --verify "$2^{commit}")"
  mb="$(git merge-base "$1" "$head")"
  pid="$(git diff "$mb" "$head" | git patch-id --stable | cut -d' ' -f1)"
  printf '%s %s %s\n' "$head" "$mb" "${pid:-empty}"
}

cmd="${1:-}"; shift || true
case "$cmd" in
  pin)
    [ $# -eq 2 ] || { echo "usage: verdict.sh pin <base_ref> <head_ref>" >&2; exit 64; }
    read -r head mb pid < <(pin "$1" "$2")
    echo "head=$head base=$mb patch_id=$pid"
    ;;
  record)
    [ $# -ge 5 ] || { echo "usage: verdict.sh record <id> <verdict> <base_ref> <head_ref> <verifier> [notes_file]" >&2; exit 64; }
    id="$1"; verdict="$2"; base_ref="$3"; head_ref="$4"; verifier="$5"; notes="${6:-}"
    case "$verdict" in PASS|PASS+NOTES|FAIL) ;; *) echo "verdict must be PASS, PASS+NOTES or FAIL" >&2; exit 64;; esac
    read -r head mb pid < <(pin "$base_ref" "$head_ref")
    files="$(git diff --name-only "$mb" "$head")"
    mkdir -p "$dir"
    ID="$id" V="$verdict" BR="$base_ref" H="$head" MB="$mb" P="$pid" W="$verifier" N="$notes" F="$files" \
      python3 -c 'import json,os,datetime
e=os.environ
print(json.dumps({"id":e["ID"],"verdict":e["V"],"head_sha":e["H"],"base_ref":e["BR"],
 "base_sha":e["MB"],"patch_id":e["P"],"verifier":e["W"],"notes_file":e["N"] or None,
 "files":[f for f in e["F"].splitlines() if f],
 "at":datetime.datetime.now(datetime.timezone.utc).isoformat(timespec="seconds")},indent=2))' \
      > "$dir/$id.json"
    echo "$verdict head=${head:0:12} base=${mb:0:12} patch=${pid:0:12} -> $dir/$id.json"
    ;;
  check)
    [ $# -eq 3 ] || { echo "usage: verdict.sh check <id> <base_ref> <head_ref>" >&2; exit 64; }
    f="$dir/$1.json"
    [ -f "$f" ] || { echo "VOID: no verdict at $f"; exit 1; }
    read -r v0 h0 b0 p0 < <(python3 -c 'import json,sys
d=json.load(open(sys.argv[1])); print(d["verdict"],d["head_sha"],d["base_sha"],d["patch_id"])' "$f")
    [ "$v0" = "FAIL" ] && { echo "VOID: recorded verdict is FAIL"; exit 1; }
    read -r head mb pid < <(pin "$2" "$3")
    if [ "$head" = "$h0" ]; then
      echo "VALID: $v0 at ${head:0:12}"; exit 0
    fi
    if [ "$pid" = "$p0" ]; then
      echo "SAME PATCH on new head ${head:0:12} (was ${h0:0:12}): re-run gate_cmd here."
      touched="$(python3 -c 'import json,sys; print("\n".join(json.load(open(sys.argv[1]))["files"]))' "$f")"
      if [ "$mb" != "$b0" ] && [ -n "$touched" ]; then
        moved="$(printf '%s\n' "$touched" | xargs git diff --name-only "$b0" "$mb" -- 2>/dev/null || true)"
        [ -n "$moved" ] && { echo "Base moved under these files; re-run the scenarios too:"; printf '  %s\n' $moved; }
      fi
      exit 2
    fi
    echo "VOID: patch changed (${p0:0:12} -> ${pid:0:12}); verify again."; exit 1
    ;;
  flaky)
    [ $# -eq 2 ] || { echo "usage: verdict.sh flaky <test> <head_ref>" >&2; exit 64; }
    test_id="$(printf '%s' "$1" | tr '\t\n' '  ')"
    head="$(git rev-parse --verify "$2^{commit}")"
    ledger="$state/flaky.tsv"
    mkdir -p "$state"
    [ -s "$ledger" ] || printf 'test\tsha\tdate\n' > "$ledger"
    printf '%s\t%s\t%s\n' "$test_id" "$head" "$(date -u +%Y-%m-%dT%H:%M:%SZ)" >> "$ledger"
    n="$(awk -F'\t' -v t="$test_id" 'NR>1 && $1==t' "$ledger" | wc -l | tr -d ' ')"
    echo "FLAKY: '$test_id' at ${head:0:12} (seen $n time(s)) -> $ledger"
    ;;
  *)
    sed -n '2,18p' "$0" >&2; exit 64 ;;
esac
