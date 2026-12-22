#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|MultiEdit): blocks edits to frozen acceptance plans.
# A plan is frozen when its folder holds a FROZEN file. To change it, the lead
# approves a decision card, and the orchestrator deletes FROZEN, edits, and
# re-freezes with the card id inside FROZEN.
set -u
path="$(python3 -c 'import json,sys
try: d=json.load(sys.stdin); print(d.get("tool_input",{}).get("file_path",""))
except Exception: print("")')"
[ -z "$path" ] && exit 0
dir="$(dirname "$path")"
while [ "$dir" != "/" ] && [ "$dir" != "." ]; do
  if [ -f "$dir/FROZEN" ]; then
    echo "Blocked: $path is in a frozen acceptance plan ($dir/FROZEN). Changing it needs an approved decision card." >&2
    exit 2
  fi
  dir="$(dirname "$dir")"
done
exit 0
