#!/usr/bin/env bash
# SubagentStop hook: an hstack worker or verifier may not stop without the report the
# orchestrator parses (skills/hstack/worker.md): STATUS:, SHA: and Gate: lines. If one is
# missing, the subagent is sent back once with what is missing; never loops.
# Applies to agent types hstack-worker and hstack-verifier (plugin-prefixed or not), and
# to any type listed in $HSTACK_REPORT_AGENTS (comma-separated). Other subagents pass.
# Escape: start the session with HSTACK_HOOKS_OFF=report-guard.
set -u
case ",${HSTACK_HOOKS_OFF:-}," in *,report-guard,*|*,all,*) exit 0 ;; esac
read -r -d '' PY <<'PYEOF'
import json, os, re, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
if d.get("stop_hook_active"):
    sys.exit(0)                                       # block once, never loop
kind = (d.get("agent_type") or "").strip()
extra = [x.strip() for x in os.environ.get("HSTACK_REPORT_AGENTS", "").split(",") if x.strip()]
base = kind.split(":")[-1]
if not (re.fullmatch(r"hstack-(worker|verifier)", base) or kind in extra or base in extra):
    sys.exit(0)

msg = d.get("last_assistant_message")
if msg is None:                                       # older payloads: read the transcript
    msg = ""
    path = d.get("agent_transcript_path") or ""
    try:
        for line in open(os.path.expanduser(path), encoding="utf-8", errors="replace"):
            try:
                e = json.loads(line)
            except Exception:
                continue
            m = e.get("message") or {}
            if e.get("type") == "assistant" or m.get("role") == "assistant":
                c = m.get("content")
                if isinstance(c, str):
                    text = c
                else:
                    text = "\n".join(b.get("text", "") for b in c or [] if isinstance(b, dict) and b.get("type") == "text")
                if text.strip():
                    msg = text
    except Exception:
        sys.exit(0)

LEAD = r"^[\s>*_`|-]*"
need = {
    "STATUS:": LEAD + r"STATUS[*_`]*\s*:\s*[*_`]*\s*(PASS|ISSUES|BLOCKED|FAIL|PASS\+NOTES)\b",
    "SHA:": LEAD + r"SHA[*_`]*\s*:\s*\S+",
    "Gate:": LEAD + r"Gate[*_`]*\s*:\s*\S+",
}
missing = [k for k, rx in need.items() if not re.search(rx, msg or "", re.M | re.I)]
if not missing:
    sys.exit(0)
print(json.dumps({"decision": "block", "reason":
    "Your final message is missing: " + ", ".join(missing) + ". End with the report block from "
    "worker.md: `STATUS: PASS | ISSUES | BLOCKED`, `SHA: <head sha>  BASE: <base sha>` "
    "(write `SHA: none` if you made no commit), `Gate: <command> → <result>` (or "
    "`Gate: not run — <why>`), then Changed / Proved by / Open. Do not redo the work; "
    "only write the report."}))
sys.exit(0)
PYEOF
python3 -c "$PY"
