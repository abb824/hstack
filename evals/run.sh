#!/usr/bin/env bash
# Run hstack's evals headless with `claude -p`. Costs tokens: never wired into CI.
#
#   evals/run.sh triggers [--skill review land]     # does each skill fire / stay quiet?
#   evals/run.sh router                              # does the router pick the playbook?
#   evals/run.sh behavior [--case trap] [--arm both] # fixture repos, with vs without plugin
#   evals/run.sh all --runs 3 --model <model>
#   evals/run.sh <suite> --dry-run                   # print the commands, spend nothing
#   evals/run.sh selftest                            # free: prove the behavior checkers
#
# Results go to evals/results/<timestamp>/ (gitignored). How to read them: docs/EVALS.md.
set -euo pipefail
here="$(cd "$(dirname "$0")" && pwd)"
if [ "${1:-}" = selftest ]; then exec bash "$here/behavior/selftest.sh"; fi
case " $* " in *" --dry-run "*) ;; *)
  if [ -n "${CI:-}" ] && [ -z "${HSTACK_EVALS_IN_CI:-}" ]; then
    echo "evals/run.sh spends tokens; refusing in CI. Set HSTACK_EVALS_IN_CI=1 to force." >&2; exit 2
  fi;;
esac
exec python3 "$here/runner.py" "$@"
