#!/usr/bin/env bash
# The numbers that tell you whether the factory is getting better.
#   scripts/weekly-metrics.sh [since]   (default: 7.days)
set -euo pipefail
since="${1:-7.days}"
total=$(git log --since="$since" --no-merges --format=%s | wc -l | tr -d ' ')
fixes=$(git log --since="$since" --no-merges --format=%s | grep -Eci '^(fix|hotfix|revert)' || true)
echo "commits: $total"
echo "fix share: $fixes/$total$( [ "$total" -gt 0 ] && echo " ($((100*fixes/total))%)")"
echo "QA rounds per stage, failures tagged plan/data, lead hours: read them from .hstack/state/batches/ and .hstack/state/metrics/ (written by the lessons-to-checks skill)."
