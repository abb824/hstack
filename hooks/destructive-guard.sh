#!/usr/bin/env bash
# PreToolUse hook (Bash): asks the human (permission "ask", never a silent deny) before a
# command that loses work or data:
#   - rm -r outside the current worktree / scratch / temp dirs, or of the worktree itself;
#   - git push --force / -f / +ref, remote branch deletes (--delete, -d, :branch);
#   - git reset --hard, git clean -f, checkout/restore of everything, while work is uncommitted;
#   - SQL DROP / TRUNCATE, DELETE or UPDATE without WHERE;
#   - migrate reset / fresh, db:drop / db:reset, manage.py flush, prisma --force-reset;
#   - terraform destroy, kubectl delete, helm uninstall, docker volume rm / prune -a;
#   - shell obfuscation (${IFS}, base64 piped to a shell).
# String matching, best effort: it is a net for mistakes, not a security boundary. For hard
# stops add permission deny rules. In a run with no human to answer, "ask" stops the
# command: plan unattended runs so they never need these.
# Escape: start the session with HSTACK_HOOKS_OFF=destructive-guard.
set -u
case ",${HSTACK_HOOKS_OFF:-}," in *,destructive-guard,*|*,all,*) exit 0 ;; esac
read -r -d '' PY <<'PYEOF'
import json, os, re, shlex, subprocess, sys
try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
if d.get("tool_name") != "Bash":
    sys.exit(0)
cmd = (d.get("tool_input") or {}).get("command", "") or ""
cwd = d.get("cwd") or os.getcwd()

def ask(why):
    print(json.dumps({"hookSpecificOutput": {
        "hookEventName": "PreToolUse", "permissionDecision": "ask",
        "permissionDecisionReason": f"[hstack destructive-guard] {why}. Approve only if you meant it."}}))
    sys.exit(0)

def git(*args):
    try:
        r = subprocess.run(["git", "-C", cwd, *args], capture_output=True, text=True, timeout=5)
        return r.stdout.strip() if r.returncode == 0 else ""
    except Exception:
        return ""

# Hide commit / PR message text so prose like "drop table support" does not trip SQL checks.
masked = re.sub(r"""(\s(?:-m|--message|--title|--body|-t|-b)[=\s]+)("(?:[^"\\]|\\.)*"|'[^']*')""",
                r'\1""', cmd)
low = masked.lower()

if re.search(r"\$\{?ifs\}?|base64\s+(-d|--decode)[^|]*\|\s*(ba|z)?sh\b", low):
    ask("Shell obfuscation (IFS splitting or base64 piped to a shell)")

root = git("rev-parse", "--show-toplevel")
home = os.path.expanduser("~")
safe_roots = [p for p in (root, d.get("scratchpad_dir"), os.environ.get("TMPDIR"), "/tmp",
                          "/private/tmp", "/var/tmp", "/var/folders", "/private/var/folders") if p]
ARTIFACT = re.compile(r"(^|/)(node_modules|\.next|\.nuxt|dist|build|out|coverage|__pycache__|\.cache|"
                      r"\.turbo|\.pytest_cache|\.mypy_cache|\.ruff_cache|\.tox|\.venv|venv|target|"
                      r"htmlcov|[^/]+\.egg-info|\.parcel-cache|\.svelte-kit)/?\*?$")

def rm_target_ok(t):
    if re.search(r"[$`]", t) or t in ("*", ".", "..", "./", "../", "/") or t.startswith("~"):
        return False
    if ARTIFACT.search(t.rstrip("/")):
        return True
    p = os.path.realpath(os.path.join(cwd, t))
    if p in ("/", home) or (root and p == os.path.realpath(root)) or "/.git" in p + "/" and \
            re.search(r"/\.git(/|$)", p):
        return False
    return any(p == os.path.realpath(s) or p.startswith(os.path.realpath(s).rstrip("/") + "/")
               for s in safe_roots)

dirty = None
def has_uncommitted():
    global dirty
    if dirty is None:
        dirty = bool(git("status", "--porcelain"))
    return dirty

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

def check(text, depth=0):
    for seg in segments(text):
        try:
            w = shlex.split(seg, comments=True)
        except ValueError:
            w = seg.split()
        while w and (re.match(r"^[A-Za-z_]\w*=", w[0]) or w[0] in ("sudo", "env", "command", "nohup", "time", "xargs", "exec")):
            w = w[1:]
        if not w:
            continue
        prog = os.path.basename(w[0])
        s = " ".join(w).lower()
        if prog in ("bash", "sh", "zsh") and len(w) > 2 and w[1] == "-c":
            if depth < 3:
                check(w[2], depth + 1)
            continue
        if prog == "rm":
            flags = "".join(a.lstrip("-") for a in w[1:] if a.startswith("-") and not a.startswith("--")) \
                + " ".join(a for a in w[1:] if a.startswith("--"))
            if re.search(r"[rR]|recursive", flags):
                bad = [t for t in w[1:] if not t.startswith("-") and not rm_target_ok(t)]
                if bad:
                    ask(f"Recursive delete outside the worktree or scratch dir: {' '.join(bad)[:120]}")
        if prog == "find" and ("-delete" in w or re.search(r"-exec\s+rm\b", s)):
            start = next((a for a in w[1:] if not a.startswith("-")), ".")
            if not rm_target_ok(start):
                ask(f"find … -delete outside the worktree or scratch dir: {start}")
        if prog == "git":
            rest = w[1:]
            i = 0
            while i < len(rest) and rest[i].startswith("-"):
                i += 2 if rest[i] in ("-C", "-c") else 1
            sub, args = (rest[i], rest[i + 1:]) if i < len(rest) else ("", [])
            if sub == "push":
                if any(a in ("-f", "--force", "--mirror") or a.startswith("--force") or
                       (re.match(r"^-[a-z]*f[a-z]*$", a)) for a in args) or any(a.startswith("+") for a in args):
                    ask("Force-push rewrites remote history")
                if any(a in ("-d", "--delete", "--prune") for a in args) or \
                        any(re.match(r"^:[^/]", a) for a in args if not a.startswith("-")):
                    ask("Deletes a remote branch")
            if sub == "reset" and "--hard" in args and has_uncommitted():
                ask("git reset --hard with uncommitted work")
            if sub == "clean" and any(re.match(r"^-[a-z]*f", a) or a == "--force" for a in args) \
                    and git("ls-files", "--others", *([] if any("x" in a for a in args if a.startswith("-")) else ["--exclude-standard"])):
                ask("git clean -f deletes untracked files")
            if sub in ("checkout", "restore") and any(a in (".", ":/") for a in args) and has_uncommitted():
                ask(f"git {sub} of the whole tree discards uncommitted work")
            if sub == "stash" and args[:1] in (["drop"], ["clear"]):
                ask(f"git stash {args[0]} deletes stashed work")

check(masked)

checks = [
    (r"\bdrop\s+(table|database|schema|index|view|materialized\s+view|user|role)\b", "SQL DROP"),
    (r"\btruncate\s+(table\s+)?[\w.\"`]+", "SQL TRUNCATE"),
    (r"\bdelete\s+from\s+[\w.\"`]+(?![^;\"']*\bwhere\b)", "SQL DELETE without WHERE"),
    (r"\bupdate\s+[\w.\"`]+\s+set\b(?![^;\"']*\bwhere\b)", "SQL UPDATE without WHERE"),
    (r"\bmigrate(:|\s+)(reset|fresh|refresh|rollback\s+--all)\b|\bdb:(drop|reset|schema:load)\b"
     r"|manage\.py\s+(flush|reset_db)\b|--force-reset\b|--accept-data-loss\b|\bdropdb\b", "Database reset"),
    (r"\bterraform\s+(destroy|apply\b[^;|&]*-destroy)\b|\bpulumi\s+destroy\b", "Infrastructure destroy"),
    (r"\bkubectl\s+(delete|drain)\b|\bhelm\s+(uninstall|delete)\b", "Cluster delete"),
    (r"\bdocker\s+(volume\s+(rm|prune)|system\s+prune\b[^;|&]*(-a|--volumes))", "Docker volume delete"),
    (r"\bgh\s+repo\s+delete\b|\bgh\s+release\s+delete\b", "GitHub delete"),
    (r"\bmkfs(\.\w+)?\s|\bdd\s+[^;|&]*of=/dev/", "Disk overwrite"),
]
for rx, label in checks:
    if re.search(rx, low):
        ask(label)
sys.exit(0)
PYEOF
python3 -c "$PY"
