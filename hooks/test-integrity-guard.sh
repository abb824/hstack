#!/usr/bin/env bash
# PreToolUse hook (Edit|Write|MultiEdit|Bash): stops an agent from making a test pass by
# weakening the test. Blocks, unless the path is in the active batch card's `owned`:
#   - deleting or moving away a test file or test folder (rm, git rm, unlink, mv);
#   - adding skip / only / xfail markers (.skip, .only, xit, xdescribe, @pytest.mark.skip,
#     t.Skip, @Disabled, #[ignore] ...);
#   - removing test cases from a test file;
#   - editing test-runner config (jest/vitest/playwright/cypress/mocha config, conftest.py,
#     pytest.ini, sitecustomize.py, test setup files).
# Active batch: $HSTACK_BATCH, else the id in <state_dir>/active-batch; its card is
# <state_dir>/batches/<id>.json. Escape: put the path in the card's `owned`, or start the
# session with HSTACK_HOOKS_OFF=test-integrity-guard.
set -u
case ",${HSTACK_HOOKS_OFF:-}," in *,test-integrity-guard,*|*,all,*) exit 0 ;; esac
read -r -d '' PY <<'PYEOF'
import fnmatch, json, os, re, shlex, subprocess, sys

try:
    d = json.load(sys.stdin)
except Exception:
    sys.exit(0)
tool = d.get("tool_name", "")
ti = d.get("tool_input") or {}
cwd = d.get("cwd") or os.getcwd()

def git(*args, at=cwd):
    try:
        return subprocess.run(["git", "-C", at, *args], capture_output=True, text=True,
                              timeout=5).stdout.strip()
    except Exception:
        return ""

root = git("rev-parse", "--show-toplevel") or cwd

def state_dirs():
    rel = ".hstack/state"
    for base in (root, os.environ.get("CLAUDE_PROJECT_DIR", "")):
        pol = os.path.join(base, ".hstack/policy.md") if base else ""
        if pol and os.path.isfile(pol):
            for line in open(pol, encoding="utf-8", errors="replace"):
                m = re.match(r"state_dir:\s*(\S+)", line)
                if m:
                    rel = m.group(1)
                    break
            break
    bases = [root, os.environ.get("CLAUDE_PROJECT_DIR", "")]
    common = git("rev-parse", "--path-format=absolute", "--git-common-dir")
    if common:
        bases.append(os.path.dirname(common))        # main checkout of a worktree
    out = []
    for b in bases:
        if b:
            p = rel if os.path.isabs(rel) else os.path.join(b, rel)
            if p not in out:
                out.append(p)
    return out

def owned_globs():
    bid = os.environ.get("HSTACK_BATCH", "").strip()
    for sd in state_dirs():
        if not bid:
            try:
                bid = open(os.path.join(sd, "active-batch")).read().strip()
            except Exception:
                continue
        card = os.path.join(sd, "batches", bid + ".json")
        if bid and os.path.isfile(card):
            try:
                return bid, [g for g in json.load(open(card)).get("owned", []) if isinstance(g, str)]
            except Exception:
                return bid, []
    return bid, []

def rel(p):
    p = os.path.normpath(os.path.join(cwd, os.path.expanduser(p)))
    try:
        r = os.path.relpath(p, root)
    except ValueError:
        return p
    return p if r.startswith("..") else r

def is_owned(path, globs):
    r = rel(path)
    for g in globs:
        g = g.rstrip("/")
        if fnmatch.fnmatch(r, g) or r == g or r.startswith(g + "/") \
                or (g.endswith("/**") and (r == g[:-3] or r.startswith(g[:-2]))):
            return True
    return False

TEST_DIR = re.compile(r"(^|/)(tests?|__tests__|specs?|e2e|testing)(/|$)")
TEST_FILE = re.compile(r"(\.(test|spec|e2e)\.[cm]?[jt]sx?$|_test\.(go|py|rb|exs?)$|(^|/)test_[^/]*\.py$"
                       r"|_spec\.rb$|(Test|Tests|IT)\.(java|kt|cs|scala)$|\.(test|spec)\.(php|dart)$)")
RUNNER_CFG = re.compile(r"(^|/)((jest|vitest|vite|playwright|cypress|karma|mocha|ava|wdio)\.config\.[cm]?[jt]s"
                        r"|(jest|vitest)\.(setup|workspace)\.[cm]?[jt]s|\.mocharc(\.[a-z]+)?|vitest\.workspace\.json"
                        r"|conftest\.py|pytest\.ini|sitecustomize\.py|usercustomize\.py|phpunit\.xml(\.dist)?)$")
CODE_EXT = re.compile(r"\.([cm]?[jt]sx?|py|go|rb|java|kt|cs|rs|php|dart|scala|exs?|swift)$")
SKIP = re.compile(r"(\b(it|test|describe|context|suite|specify|bench)\.(skip|only|todo|fixme|failing)\b"
                  r"|(?<![.\w$])(xit|xtest|xdescribe|xcontext|xspecify|fit|fdescribe)\s*\("
                  r"|@pytest\.mark\.(skip|skipif|xfail)\b|\bpytest\.(skip|xfail|importorskip)\s*\("
                  r"|@unittest\.(skip|skipIf|skipUnless|expectedFailure)\b|\bself\.skipTest\s*\("
                  r"|\bt\.Skip(f|Now)?\s*\(|@(Disabled|Ignore)\b|#\[ignore\]|\bSkip\s*=\s*\""
                  r"|\bmarkTestSkipped\s*\(|\$this->markTestIncomplete\s*\()")
CASE = re.compile(r"(\b(it|test|specify)\s*\(|\bdef test_\w*\s*\(|\bfunc Test\w*\s*\(|@Test\b|#\[test\]"
                  r"|\[(Fact|Theory|Test)\b)")
CFG_KEYS = re.compile(r"(passWithNoTests|testPathIgnorePatterns|modulePathIgnorePatterns|collect_ignore"
                      r"|--deselect|\[tool\.pytest|\"jest\"\s*:|addopts)")

def is_test(p):
    r = rel(p)
    return bool(TEST_FILE.search(r) or TEST_DIR.search(r))

def count(rx, s):
    return len(rx.findall(s or ""))

def block(why, path):
    bid, _ = owned_globs()
    card = f"batch {bid}" if bid else "no active batch"
    sys.stderr.write(
        f"Blocked by test-integrity-guard: {why} ({path}; {card}).\n"
        "Impossible test → report BLOCKED, never edit the test to pass. Tests guard the spec: "
        "do not delete, skip, narrow or weaken them, and do not edit test-runner config. "
        "If a test and the spec conflict, stop and report BLOCKED (spec-conflict) with why. "
        "If this change is planned, the orchestrator lists the path in the batch card's `owned`.\n")
    sys.exit(2)

def check_file_edit(path, old, new, whole_old=None):
    if not path:
        return
    _, globs = owned_globs()
    if is_owned(path, globs):
        return
    r = rel(path)
    if RUNNER_CFG.search(r):
        block("edits test-runner config", r)
    if re.search(r"(^|/)(package\.json|pyproject\.toml|setup\.cfg|tox\.ini)$", r) \
            and count(CFG_KEYS, new) > count(CFG_KEYS, old):
        block("changes test-runner settings", r)
    if CODE_EXT.search(r) and count(SKIP, new) > count(SKIP, old):
        block("adds a skip / only / xfail marker", r)
    if is_test(path) and CODE_EXT.search(r) and count(CASE, new) < count(CASE, old):
        block("removes test cases", r)

if tool in ("Edit", "Write", "MultiEdit"):
    path = ti.get("file_path", "")
    if tool == "Edit":
        check_file_edit(path, ti.get("old_string", ""), ti.get("new_string", ""))
    elif tool == "MultiEdit":
        edits = ti.get("edits") or []
        check_file_edit(path, "\n".join(e.get("old_string", "") for e in edits),
                        "\n".join(e.get("new_string", "") for e in edits))
    else:
        try:
            old = open(os.path.join(cwd, path), encoding="utf-8", errors="replace").read()
        except Exception:
            old = ""
        check_file_edit(path, old, ti.get("content", ""))
    sys.exit(0)

if tool != "Bash":
    sys.exit(0)
cmd = ti.get("command", "") or ""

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

_, globs = owned_globs()
for seg in segments(cmd):
    try:
        w = shlex.split(seg, comments=True)
    except ValueError:
        w = seg.split()
    while w and (re.match(r"^\w+=", w[0]) or w[0] in ("sudo", "command", "env", "xargs", "nohup", "time")):
        w = w[1:]
    if not w:
        continue
    prog = os.path.basename(w[0])
    args = [a for a in w[1:] if not a.startswith("-")]
    targets = []
    if prog in ("rm", "unlink", "shred", "trash"):
        targets = args
    elif prog == "git" and len(w) > 1 and w[1] == "rm":
        targets = [a for a in w[2:] if not a.startswith("-")]
    elif prog in ("mv", "git") and (prog == "mv" or (len(w) > 1 and w[1] == "mv")):
        a = args if prog == "mv" else [x for x in w[2:] if not x.startswith("-")]
        if len(a) >= 2 and not is_test(a[-1]):
            targets = a[:-1]                  # moving tests out of the way
    elif prog == "find" and "-delete" in w:
        targets = [x for x in w[1:] if not x.startswith("-")][:1]
    for t in targets:
        if (is_test(t) or RUNNER_CFG.search(rel(t))) and not is_owned(t, globs):
            block("deletes or moves a test file", t)
    # in-place writes from the shell: sed -i, perl -i, tee, cp, >, >>
    writes = re.findall(r">>?\s*([^\s;&|>]+)", seg)
    if prog in ("sed", "perl", "gsed") and any(a.startswith("-i") or a.startswith("-pi") for a in w):
        writes += [a for a in w[1:] if not a.startswith("-")][1:]
    if prog == "tee":
        writes += args
    if prog in ("cp", "install") and len(args) >= 2:
        writes.append(args[-1])
    for t in writes:
        if is_owned(t, globs):
            continue
        if RUNNER_CFG.search(rel(t)):
            block("edits test-runner config from the shell", t)
        if is_test(t) and (SKIP.search(cmd) or re.search(r"\b(skip|only|xfail|xit|xdescribe|Disabled)\b", cmd)):
            block("adds a skip / only marker from the shell", t)
sys.exit(0)
PYEOF
python3 -c "$PY"
