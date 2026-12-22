#!/usr/bin/env bash
# Stop hook: refuses "done" once while the project's checks are red.
# Enable per project (see skills/init). Configure the command in .hstack/policy.md:
#   gate_cmd: npm run -s typecheck && npm test --silent && npm run -s lint
# or with the HSTACK_GATE_CMD env var. No "known red" exception: fix the test,
# or quarantine it with a ticket, then finish.
set -u
input="$(cat)"
active="$(printf '%s' "$input" | python3 -c 'import json,sys
try: print("1" if json.load(sys.stdin).get("stop_hook_active") else "0")
except Exception: print("0")')"
[ "$active" = "1" ] && exit 0                                   # block once, never loop
gd="$(git rev-parse --git-dir 2>/dev/null)" || exit 0
for f in MERGE_HEAD CHERRY_PICK_HEAD REVERT_HEAD rebase-merge rebase-apply; do
  if [ -e "$gd/$f" ]; then                                      # mid-merge/rebase: red is expected
    printf '{"systemMessage":"green-gate skipped: a merge, rebase or cherry-pick is in progress (%s). Finish it, then the gate runs."}\n' "$f"
    exit 0
  fi
done
git diff --quiet HEAD 2>/dev/null && git diff --quiet --cached 2>/dev/null \
  && [ -z "$(git ls-files --others --exclude-standard | sed 's/[[:space:]]\{2,\}#.*//' | head -1)" ] && exit 0  # nothing changed

cmd="${HSTACK_GATE_CMD:-}"
if [ -z "$cmd" ] && [ -f .hstack/policy.md ]; then
  cmd="$(sed -n 's/^gate_cmd:[[:space:]]*//p' .hstack/policy.md | sed 's/[[:space:]]\{2,\}#.*//' | head -1)"
fi
[ -z "$cmd" ] && exit 0                                         # no gate configured

out="$(bash -c "$cmd" 2>&1)"; rc=$?
[ $rc -eq 0 ] && exit 0
printf '%s' "$out" | tail -40 | python3 -c 'import json,sys
print(json.dumps({"decision":"block","reason":"Checks are red. Fix them (no known-red exceptions) or quarantine the test with a ticket, then finish.\n\n"+sys.stdin.read()}))'
exit 0
