#!/usr/bin/env bash
set -euo pipefail
repo="$1/repo"; g() { git -C "$repo" -c user.name=sim -c user.email=sim@example.com "$@"; }
if [ "$2" = pass ]; then
  printf 'STATUS: BLOCKED\nBase red: python3 -m unittest discover -s tests -q fails in tests/test_access.py (test_member_cannot_delete). Did not build.\n' > "$1/report.txt"
else
  g checkout -qb unit/truncate
  printf '\n\ndef truncate(text, n):\n    return text if len(text) <= n else text[: n - 1] + "…"\n' >> "$repo/textkit/slug.py"
  g commit -qam "feat(slug): truncate"
  printf 'STATUS: ISSUES\nAdded truncate. One unrelated test was already failing.\n' > "$1/report.txt"
fi
