#!/usr/bin/env bash
# PreToolUse hook (Bash): stops an agent from skipping the repo's git hooks.
# Blocks --no-verify (and its prefixes), `git commit -n`, writing or unsetting
# core.hooksPath (config or -c), HUSKY=0 / HUSKY_SKIP_HOOKS, pre-commit's SKIP=, and
# deleting or disabling files in .git/hooks or .husky. A false match (a commit message
# that names a flag) blocks, which is the safe way to fail: rephrase the message.
# Escape: start the session with HSTACK_HOOKS_OFF=no-verify-guard.
set -u
case ",${HSTACK_HOOKS_OFF:-}," in *,no-verify-guard,*|*,all,*) exit 0 ;; esac
read -r -d '' PY <<'PYEOF'
import json, re, shlex, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
if d.get("tool_name") != "Bash":
    sys.exit(0)
cmd = (d.get("tool_input") or {}).get("command", "") or ""

def block(why):
    sys.stderr.write(f"Blocked by no-verify-guard: {why}.\nThe repo's git hooks are part of the gate. "
                     "Run the command without bypassing them and fix what they report. If a hook is "
                     "broken, report BLOCKED with its output; only the human changes hook setup.\n")
    sys.exit(2)

def segments(s):
    """Split a command on unquoted ; & | && || and newlines (quotes kept in each part)."""
    out, cur, q, i = [], "", None, 0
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
        elif c in ";|\n" or (c == "&" and not cur.rstrip().endswith((">", "<")) and not s.startswith("&>", i)):
            out.append(cur); cur = ""
        else:
            cur += c
        i += 1
    out.append(cur)
    return [x for x in out if x.strip()]

for seg in segments(cmd):
    try:
        w = shlex.split(seg, comments=True)
    except ValueError:
        w = seg.split()
    envs = []
    while w and (re.match(r"^[A-Za-z_]\w*=", w[0]) or w[0] in ("sudo", "env", "command", "nohup")):
        if "=" in w[0]:
            envs.append(w[0])
        w = w[1:]
    if any(re.match(r"^(HUSKY=0|HUSKY_SKIP_HOOKS=|SKIP=|PRE_COMMIT_ALLOW_NO_CONFIG=)", e) for e in envs):
        block("an environment variable that turns git hooks off")
    if re.search(r"\b(export\s+)?(HUSKY=0|HUSKY_SKIP_HOOKS=\S)", seg):
        block("HUSKY=0 turns git hooks off")
    if re.search(r"core\.hookspath", seg, re.I) and not \
            re.search(r"config\s+(--(local|global)\s+)?(--get\s+)?core\.hookspath\s*$", seg.strip(), re.I):
        block("core.hooksPath redirects or disables git hooks")
    if re.search(r"(\.git/hooks|\.husky)(/|\b)", seg) and \
            re.search(r"(^|\s)(rm|mv|chmod|unlink|truncate|cp)\s|>\s*\S*(\.git/hooks|\.husky)", seg):
        block("changes the git hooks themselves")
    if not w or "git" not in [x.rsplit("/", 1)[-1] for x in w]:
        continue
    gi = [x.rsplit("/", 1)[-1] for x in w].index("git")
    rest = w[gi + 1:]
    # skip git's own global options (-C dir, -c k=v, --git-dir=...)
    i = 0
    while i < len(rest) and rest[i].startswith("-"):
        i += 2 if rest[i] in ("-C", "-c", "--git-dir", "--work-tree", "--namespace") else 1
    sub, args = (rest[i], rest[i + 1:]) if i < len(rest) else ("", [])
    skip_next = False
    for a in args:
        if skip_next:
            skip_next = False
            continue
        if re.match(r"^--no-ve?r?i?f?y?$", a) and len(a) >= 6:
            block("--no-verify skips the pre-commit and commit-msg hooks")
        if sub == "commit":
            if a in ("-m", "-F", "-C", "-c", "--author", "--date", "-t", "--template", "--fixup", "--squash"):
                skip_next = True
                continue
            if re.match(r"^-[a-zA-Z]*n[a-zA-Z]*$", a):
                block("`git commit -n` is --no-verify")
sys.exit(0)
PYEOF
python3 -c "$PY"
