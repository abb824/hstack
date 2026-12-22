#!/usr/bin/env bash
# Fails when a file that would be published contains a secret-shaped string,
# a personal path, or a term from your private denylist.
#
#   scripts/leak-scan.sh                 # scan files git would publish
#   scripts/leak-scan.sh path/to/dir     # scan a folder before you copy it in
#
# Private terms (client names, hosts, people, product words) go in
# .leakscan-denylist (gitignored) or in the file named by $HSTACK_DENYLIST.
# One case-insensitive extended regex per line; '#' starts a comment.
set -euo pipefail

root="$(git rev-parse --show-toplevel 2>/dev/null || pwd)"
deny="${HSTACK_DENYLIST:-$root/.leakscan-denylist}"

if [ $# -gt 0 ]; then
  files=$(find "$@" -type f -not -path '*/.git/*' -not -path '*/node_modules/*')
else
  files=$(cd "$root" && git ls-files --cached --others --exclude-standard | sed "s|^|$root/|")
fi

# Generic patterns: secrets, personal paths, private addresses, e-mails.
generic=(
  'sk-(ant|proj|live)-[A-Za-z0-9_-]{10,}'
  'gh[pousr]_[A-Za-z0-9]{20,}'
  'xox[abpr]-[A-Za-z0-9-]{10,}'
  'AKIA[0-9A-Z]{16}'
  '-----BEGIN [A-Z ]*PRIVATE KEY-----'
  '/Users/[a-z][a-z0-9._-]+/'
  '/home/[a-z][a-z0-9._-]+/'
  '\b([0-9]{1,3}\.){3}[0-9]{1,3}\b'
  '[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[a-z]{2,}'
)
# Allowed hits for the generic patterns (placeholders and public addresses).
allow='127\.0\.0\.1|0\.0\.0\.0|noreply@anthropic\.com|you@example\.com|@example\.(com|org)|/Users/you/|/home/you/|([0-9]+\.){2}[0-9]+\.[0-9]+-?[a-z]'

status=0
scan() { # $1 = regex, $2 = label, $3 = apply allowlist (1/0)
  local hits
  hits=$(printf '%s\n' "$files" | grep -v '\.leakscan-denylist$' | tr '\n' '\0' \
    | xargs -0 grep -InHiE -e "$1" 2>/dev/null || true)
  [ "$3" = 1 ] && hits=$(printf '%s\n' "$hits" | grep -viE "$allow" || true)
  hits=$(printf '%s\n' "$hits" | grep -v '^$' || true)
  if [ -n "$hits" ]; then
    printf '\n[%s] %s\n%s\n' "$2" "$1" "$(printf '%s\n' "$hits" | sed "s|^$root/||" | head -20)"
    status=1
  fi
}

for p in "${generic[@]}"; do scan "$p" generic 1; done

if [ -f "$deny" ]; then
  while IFS= read -r term; do
    term="${term%%#*}"; term="$(printf '%s' "$term" | sed 's/[[:space:]]*$//')"
    [ -z "$term" ] && continue
    scan "$term" denylist 0
  done < "$deny"
else
  echo "note: no denylist at $deny (only generic patterns checked)" >&2
fi

if [ $status -eq 0 ]; then echo "leak-scan: clean"; else echo; echo "leak-scan: FAILED"; fi
exit $status
