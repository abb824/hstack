#!/usr/bin/env bash
# PreCompact hook (matchers manual|auto): appends one line to
# <state_dir>/checkpoints.log (time, trigger, branch, head, active batch) and prints
# instructions that Claude Code adds to the compaction summary, so the resume pointers
# survive. Local only: no network, no model call.
# Optional second entry, SessionStart with matcher "compact": the same script then adds
# a context note telling the agent what to re-read after the compaction.
# Escape: start the session with HSTACK_HOOKS_OFF=precompact-checkpoint.
set -u
case ",${HSTACK_HOOKS_OFF:-}," in *,precompact-checkpoint,*|*,all,*) exit 0 ;; esac
read -r -d '' PY <<'PYEOF'
import datetime, json, os, re, subprocess, sys
try:
    d = json.load(sys.stdin)
except Exception:
    d = {}
cwd = d.get("cwd") or os.environ.get("CLAUDE_PROJECT_DIR") or os.getcwd()
event = d.get("hook_event_name", "PreCompact")

def git(*a):
    try:
        r = subprocess.run(["git", "-C", cwd, *a], capture_output=True, text=True, timeout=5)
        return r.stdout.strip() if r.returncode == 0 else ""
    except Exception:
        return ""

root = git("rev-parse", "--show-toplevel") or cwd
state = ".hstack/state"
pol = os.path.join(root, ".hstack/policy.md")
if os.path.isfile(pol):
    for line in open(pol, encoding="utf-8", errors="replace"):
        m = re.match(r"state_dir:\s*(\S+)", line)
        if m:
            state = m.group(1)
            break
sd = state if os.path.isabs(state) else os.path.join(root, state)
batch = os.environ.get("HSTACK_BATCH", "")
if not batch:
    try:
        batch = open(os.path.join(sd, "active-batch")).read().strip()
    except Exception:
        batch = ""
runs = os.path.join(sd, "runs")
latest_run = ""
if os.path.isdir(runs):
    files = [os.path.join(runs, f) for f in os.listdir(runs) if f.endswith(".md")]
    if files:
        latest_run = os.path.relpath(max(files, key=os.path.getmtime), root)
docs = [f for f in ("CONTEXT.md", "TODO.md", "CLAUDE.md") if os.path.isfile(os.path.join(root, f))]
reread = ", ".join(docs + [".hstack/policy.md" if os.path.isfile(pol) else ""] +
                   ([latest_run] if latest_run else []) + [os.path.relpath(sd, root) + "/checkpoints.log"])
reread = ", ".join(x for x in reread.split(", ") if x)

if event == "SessionStart":
    print(json.dumps({"hookSpecificOutput": {"hookEventName": "SessionStart", "additionalContext":
        f"Context was just compacted. Before the next action, re-read: {reread}. "
        "Trust those files and git over your memory of the conversation."}}))
    sys.exit(0)

branch = git("rev-parse", "--abbrev-ref", "HEAD") or "-"
head = git("rev-parse", "--short=12", "HEAD") or "-"
dirty = "dirty" if git("status", "--porcelain") else "clean"
ts = datetime.datetime.now().astimezone().isoformat(timespec="seconds")
line = (f"{ts}\tcompact:{d.get('trigger', '?')}\tbranch:{branch}\thead:{head}\t{dirty}"
        f"\tbatch:{batch or '-'}\trun:{latest_run or '-'}\tsession:{d.get('session_id', '-')}\n")
try:
    os.makedirs(sd, exist_ok=True)
    with open(os.path.join(sd, "checkpoints.log"), "a") as f:
        f.write(line)
except Exception:
    pass
print(f"""Keep these in the summary, verbatim:
- Branch {branch} at {head} ({dirty}); active batch: {batch or 'none'}; run file: {latest_run or 'none'}.
- Open decision cards, the unit table of the current run, and the next step.
- After compaction, re-read before acting: {reread}. Files and git win over memory.""")
PYEOF
python3 -c "$PY"
exit 0
