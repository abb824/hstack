#!/usr/bin/env bash
# Compares variable NAMES (never values) across env files; prints what is
# missing where. Exit 1 on any gap.
#   scripts/env-diff.sh .env.dev .env.staging .env.prod
# For remote envs, dump names only: ssh host 'cut -d= -f1 /path/.env' > names.staging
set -euo pipefail
tmp="$(mktemp -d)"; trap 'rm -rf "$tmp"' EXIT
for f in "$@"; do
  grep -Eo '^[[:space:]]*(export[[:space:]]+)?[A-Za-z_][A-Za-z0-9_]*' "$f" \
    | sed -E 's/^[[:space:]]*(export[[:space:]]+)?//' | sort -u > "$tmp/$(basename "$f")"
done
cat "$tmp"/* | sort -u > "$tmp/.all"
bad=0
while read -r k; do
  miss=""
  for f in "$@"; do grep -qx "$k" "$tmp/$(basename "$f")" || miss="$miss $(basename "$f")"; done
  [ -n "$miss" ] && { echo "$k: missing in$miss"; bad=1; }
done < "$tmp/.all"
[ $bad -eq 0 ] && echo "env-diff: same names everywhere"
exit $bad
