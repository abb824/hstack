#!/usr/bin/env bash
# Writes everything a reviewer needs to judge one range into a single file:
# commit list, --stat, and the net diff with 10 lines of context. The reviewer
# gets the path; the orchestrator only sees the one-line summary this prints.
#
#   review-package.sh [-C REPO] <base> <head> <out>
#
# <out> is a file path, or an existing directory (the file is then named
# review-<base7>..<head7>.diff inside it). The diff runs from merge-base(base,
# head) to head, the same range verify-change uses for its patch-id, so a base
# that moved on does not pull unrelated changes into the review.
# Exit: 0 ok, 2 usage or bad ref, 3 empty range.
set -euo pipefail

usage() { echo "usage: review-package.sh [-C REPO] <base> <head> <out>" >&2; exit 2; }

repo="."
while getopts "C:h" opt; do
  case "$opt" in
    C) repo="$OPTARG" ;;
    *) usage ;;
  esac
done
shift $((OPTIND - 1))
[ $# -eq 3 ] || usage
base_ref="$1"; head_ref="$2"; out="$3"
g() { git -C "$repo" "$@"; }

g rev-parse --git-dir >/dev/null 2>&1 || { echo "review-package: not a git repo: $repo" >&2; exit 2; }
base="$(g rev-parse --verify --quiet "${base_ref}^{commit}")" || { echo "review-package: bad base: $base_ref" >&2; exit 2; }
head="$(g rev-parse --verify --quiet "${head_ref}^{commit}")" || { echo "review-package: bad head: $head_ref" >&2; exit 2; }
mb="$(g merge-base "$base" "$head")" || { echo "review-package: no common ancestor" >&2; exit 2; }
commits=$(g rev-list --count "$mb..$head")
[ "$commits" -gt 0 ] || { echo "review-package: empty range $base_ref..$head_ref" >&2; exit 3; }

b7="$(g rev-parse --short=7 "$base")"; h7="$(g rev-parse --short=7 "$head")"
[ -d "$out" ] && out="${out%/}/review-$b7..$h7.diff"
mkdir -p "$(dirname "$out")"
pid="$(g diff "$mb" "$head" | git patch-id --stable | cut -d' ' -f1)"
read -r files added deleted < <(g diff --numstat "$mb" "$head" | \
  awk '{f++; if ($1 != "-") a += $1; if ($2 != "-") d += $2} END {print f+0, a+0, d+0}')

tmp="$(mktemp "$(dirname "$out")/.review.XXXXXX")"
trap 'rm -f "$tmp"' EXIT
{
  echo "# Review package $b7..$h7"
  echo "Base: $base"
  echo "Head: $head"
  [ "$mb" = "$base" ] || echo "Merge-base: $mb (base moved on; diff taken from the merge-base)"
  echo "Patch-id: $pid"
  echo "Commits: $commits   Files: $files   Lines: +$added -$deleted"
  echo
  echo "## Commits (oldest first)"
  g log --reverse --format='- %h %s%n%w(0,2,2)%b' "$mb..$head" | sed '/^[[:space:]]*$/d'
  echo
  echo "## Files"
  echo '```'
  g diff --stat=120 --find-renames "$mb" "$head"
  echo '```'
  echo
  echo "## Diff (-U10)"
  echo '```diff'
  g diff -U10 --find-renames "$mb" "$head"
  echo '```'
} > "$tmp"
mv "$tmp" "$out"
trap - EXIT

echo "$out: $commits commits, $files files, +$added -$deleted, patch-id ${pid:0:12}"
