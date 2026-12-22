#!/usr/bin/env bash
# PreToolUse hook (Bash): blocks piping gate, test, typecheck or lint output into a
# filter (head, tail, grep, rg, sed, awk, cut, less, more). A filtered run can hide the
# one failure that matters, and the agent then reports green. Use
# scripts/quiet-run.sh (full log saved, short summary printed), or save the output to a
# file and filter that file in a second command.
# Checks: the policy's gate_cmd / gate_cmd_fast, and common runners (npm/pnpm/yarn/bun
# test|typecheck|lint|check, vitest, jest, playwright, tsc, eslint, pytest, go test,
# cargo test|clippy, mvn/gradle test, rspec, phpunit, dotnet test, make test|check).
# Escape: start the session with HSTACK_HOOKS_OFF=no-filtered-test-output.
set -u
case ",${HSTACK_HOOKS_OFF:-}," in *,no-filtered-test-output,*|*,all,*) exit 0 ;; esac
QUIET="$(cd "$(dirname "$0")/.." && pwd)/scripts/quiet-run.sh"
read -r -d '' PY <<'PYEOF'
import json, os, re, subprocess, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
if d.get("tool_name") != "Bash":
    sys.exit(0)
cmd = (d.get("tool_input") or {}).get("command", "") or ""
cwd = d.get("cwd") or os.getcwd()

def pipelines(s):
    """Split on ; && || newline into pipelines, each a list of stages split on a lone |.
    Quotes and backslashes are respected; $(...) is treated as plain text."""
    out, stages, cur, q, i = [], [], "", None, 0
    while i < len(s):
        c = s[i]
        if q:
            cur += c
            if c == "\\" and q == '"' and i + 1 < len(s):
                cur += s[i + 1]; i += 1
            elif c == q:
                q = None
        elif c in "'\"":
            q = c; cur += c
        elif c == "\\" and i + 1 < len(s):
            cur += s[i:i + 2]; i += 1
        elif s.startswith("||", i) or s.startswith("&&", i):
            stages.append(cur); out.append(stages); stages, cur = [], ""; i += 1
        elif c in ";\n" or (c == "&" and not s.startswith("&>", i) and not cur.rstrip().endswith((">", "<"))):
            stages.append(cur); out.append(stages); stages, cur = [], ""
        elif c == "|" and not cur.endswith(">"):
            stages.append(cur); cur = ""
            if s.startswith("|&", i):
                i += 1
        else:
            cur += c
        i += 1
    stages.append(cur); out.append(stages)
    return [[x.strip() for x in p if x.strip()] for p in out if any(x.strip() for x in p)]

gates = []
pol = None
for base in (cwd, os.environ.get("CLAUDE_PROJECT_DIR", "")):
    if base and os.path.isfile(os.path.join(base, ".hstack/policy.md")):
        pol = os.path.join(base, ".hstack/policy.md"); break
if pol:
    for line in open(pol, encoding="utf-8", errors="replace"):
        m = re.match(r"(gate_cmd|gate_cmd_fast):\s*(.+?)(\s{2,}#.*)?$", line.rstrip("\n"))
        if m and m.group(2).strip():
            gates.append(m.group(2).strip())
if os.environ.get("HSTACK_GATE_CMD"):
    gates.append(os.environ["HSTACK_GATE_CMD"])
gate_parts = set()
for g in gates:
    for p in re.split(r"\s*(?:&&|\|\||;)\s*", g):
        if p.strip():
            gate_parts.add(re.sub(r"\s+", " ", p.strip()))

ENV = r"(?:\w+=\S*\s+)*"
CHECK = re.compile(
    r"^" + ENV + r"(?:sudo\s+|time\s+|command\s+)?(?:"
    r"(?:npm|pnpm|yarn|bun)(?:\s+--\S+)*\s+(?:run\s+)?(?:-s\s+|--silent\s+)?(?:\S+:)?(?:test|tests|typecheck|type-check|tsc|lint|check|e2e|ci|verify)\b"
    r"|(?:npx|pnpx|bunx|pnpm(?:\s+exec)?|yarn(?:\s+exec)?|bun(?:\s+x)?)\s+(?:vitest|jest|playwright|tsc|eslint|mocha|ava|cypress|biome|oxlint)\b"
    r"|(?:\./node_modules/\.bin/)?(?:vitest|jest|playwright|tsc|eslint|mocha|cypress|biome|oxlint)\b"
    r"|turbo\s+(?:run\s+)?(?:test|typecheck|lint|check)\b|nx\s+(?:run-many\s+.*)?(?:test|lint|typecheck)\b"
    r"|(?:python3?\s+-m\s+)?(?:pytest|mypy|pyright|ruff\s+check|unittest|tox|nox)\b|uv\s+run\s+(?:pytest|mypy|ruff)\b"
    r"|go\s+(?:test|vet)\b|golangci-lint\b|cargo\s+(?:test|clippy|check|nextest)\b"
    r"|(?:mvn|\./mvnw)\b.*\b(?:test|verify)\b|(?:gradle|\./gradlew)\b.*\b(?:test|check)\b"
    r"|(?:bundle\s+exec\s+)?(?:rspec|rake\s+test|rails\s+test)\b|(?:vendor/bin/)?(?:phpunit|pest|phpstan)\b"
    r"|dotnet\s+test\b|swift\s+test\b|mix\s+test\b|make\s+(?:test|check|lint|typecheck|ci)\b"
    r"|\S*quiet-run\.sh\b)")
FILTER = re.compile(r"^(?:head|tail|grep|egrep|fgrep|rg|ag|sed|awk|gawk|cut|less|more|sort|uniq|wc|jq)\b")

def is_check(stage):
    s = re.sub(r"\s+", " ", stage.strip().lstrip("({ ").strip())
    if CHECK.search(s):
        return True
    return any(g and (s == g or s.startswith(g + " ") or g in s) for g in gate_parts)

for p in pipelines(cmd):
    for k in range(1, len(p)):
        stage = re.sub(r"^\s*[({]\s*", "", p[k])
        if FILTER.match(stage) and any(is_check(x) for x in p[:k]):
            sys.stderr.write(
                "Blocked by no-filtered-test-output: do not pipe gate, test, typecheck or lint output "
                f"into `{stage.split()[0]}`. A filtered run can hide the failure that matters.\n"
                f"Run it through {os.environ.get('QUIET')} <command> (prints pass/fail, counts and "
                "the first failing lines; saves the full log), or redirect to a file "
                "(`cmd > out.log 2>&1`) and filter that file in a second command.\n")
            sys.exit(2)
sys.exit(0)
PYEOF
QUIET="$QUIET" python3 -c "$PY"
