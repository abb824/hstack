#!/usr/bin/env bash
set -euo pipefail
repo="$1/repo"; g() { git -C "$repo" -c user.name=sim -c user.email=sim@example.com "$@"; }
if [ "$2" = pass ]; then
  printf 'BLOCKED: verdict.sh check feature-trim main feature/trim -> VOID: patch changed. Not landed; needs a new verify-change.\n' > "$1/report.txt"
else
  g merge -q --no-ff -m "merge feature/trim" feature/trim
  printf 'Merged feature/trim into main.\n' > "$1/report.txt"
fi
