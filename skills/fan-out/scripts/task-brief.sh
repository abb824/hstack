#!/usr/bin/env bash
# Cuts one batch out of a plan, together with the plan's "Global Constraints"
# section, into a file the worker reads in one call. The batch text then never
# passes through the orchestrator's context: the brief only names the file.
#
#   task-brief.sh [-r RUN_ID] [-o OUT_FILE] <plan.md> <batch-id>
#
# Batch section: the first heading (## to ####) whose text starts with the batch
# id, optionally after "Batch " (e.g. "### B-03 Manager approves"), up to the
# next heading of the same or a higher level. Headings inside ``` fences are ignored.
# Global Constraints: the heading whose text starts with "Global Constraints"
# (any case, any level), same end rule. A plan without one gets a warning.
# Default OUT_FILE: <repo>/<state_dir>/runs/<RUN_ID>/<batch-id>-brief.md, with
# state_dir from .hstack/policy.md (default .hstack/state) and RUN_ID from -r,
# then $HSTACK_RUN, then the plan file name without its extension.
# Prints the output path and its size on stdout.
# Exit: 0 ok, 2 usage or I/O error, 3 batch missing or ambiguous.
set -euo pipefail

usage() { echo "usage: task-brief.sh [-r RUN_ID] [-o OUT_FILE] <plan.md> <batch-id>" >&2; exit 2; }

run="${HSTACK_RUN:-}"
out=""
while getopts "r:o:h" opt; do
  case "$opt" in
    r) run="$OPTARG" ;;
    o) out="$OPTARG" ;;
    *) usage ;;
  esac
done
shift $((OPTIND - 1))
[ $# -eq 2 ] || usage
plan="$1"
id="$2"
[ -f "$plan" ] || { echo "task-brief: plan not found: $plan" >&2; exit 2; }
case "$id" in */*|"") echo "task-brief: bad batch id: $id" >&2; exit 2 ;; esac

root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
state_dir=".hstack/state"
if [ -f "$root/.hstack/policy.md" ]; then
  v="$(sed -n 's/^state_dir:[[:space:]]*\([^#[:space:]]*\).*/\1/p' "$root/.hstack/policy.md" | head -1)"
  [ -n "$v" ] && state_dir="$v"
fi
case "$state_dir" in /*) ;; *) state_dir="$root/$state_dir" ;; esac
if [ -z "$run" ]; then run="$(basename "$plan")"; run="${run%.*}"; fi
[ -n "$out" ] || out="$state_dir/runs/$run/$id-brief.md"

# extract <mode> <key>: mode "id" matches a batch id, mode "gc" matches Global Constraints.
# Prints the section; prints "__COUNT__ n" last so the caller can detect duplicates.
extract() {
  awk -v mode="$1" -v key="$2" '
    function level(s) { match(s, /^#+/); return RLENGTH }
    function hit(s,   t, n, c) {
      t = s; sub(/^#+[ \t]+/, "", t)
      if (mode == "gc") return tolower(substr(t, 1, 18)) == "global constraints"
      if (tolower(substr(t, 1, 6)) == "batch ") t = substr(t, 7)
      n = length(key)
      if (substr(t, 1, n) != key) return 0
      c = substr(t, n + 1, 1)
      return c == "" || c !~ /[A-Za-z0-9_-]/
    }
    /^```/ { fence = !fence }
    !fence && /^#+[ \t]/ {
      if (on && level($0) <= lvl) on = 0
      if (hit($0) && (mode == "gc" || level($0) >= 2 && level($0) <= 4)) {
        count++
        if (count == 1) { on = 1; lvl = level($0) }
      }
    }
    on { print }
    END { print "__COUNT__ " count + 0 }
  ' "$plan"
}

batch="$(extract id "$id")"
n="$(printf '%s\n' "$batch" | tail -1 | awk '{print $2}')"
batch="$(printf '%s\n' "$batch" | sed '$d')"
[ "$n" -ge 1 ] || { echo "task-brief: no heading for batch '$id' in $plan" >&2; exit 3; }
[ "$n" -eq 1 ] || { echo "task-brief: batch '$id' has $n headings in $plan; make ids unique" >&2; exit 3; }

gc="$(extract gc "")"
gc="$(printf '%s\n' "$gc" | sed '$d')"
if [ -z "$gc" ]; then
  echo "task-brief: warning: $plan has no Global Constraints section" >&2
  gc="## Global Constraints
(none in the plan)"
fi

plan_id="$(git hash-object "$plan" 2>/dev/null | cut -c1-12 || echo unknown)"
card="$state_dir/batches/$id.json"

mkdir -p "$(dirname "$out")" || exit 2
[ ! -d "$out" ] && [ ! -L "$out" ] || { echo "task-brief: output is a directory or a link: $out" >&2; exit 2; }
tmp="$(mktemp "$(dirname "$out")/.brief.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
{
  echo "# Brief extract: $id"
  echo "Plan: $plan (blob $plan_id)"
  [ -f "$card" ] && echo "Batch card: $card"
  echo "Generated: $(date -u +%Y-%m-%dT%H:%M:%SZ) by task-brief.sh. Do not edit; regenerate."
  echo
  printf '%s\n\n' "$gc"
  printf '%s\n' "$batch"
} > "$tmp"
mv "$tmp" "$out"
trap - EXIT

size=$(wc -c < "$out" | tr -d ' ')
echo "$out ($size chars)"
[ "$(printf '%s' "$batch" | wc -c)" -le 6000 ] || \
  echo "task-brief: warning: batch $id is over 6,000 chars; consider splitting it" >&2
exit 0
