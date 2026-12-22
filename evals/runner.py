#!/usr/bin/env python3
"""hstack eval runner. Called by evals/run.sh; see docs/EVALS.md.

Three suites, all headless through `claude -p` (costs tokens):
  triggers  does each skill fire on its prompts and stay quiet on near misses?
  router    does the hstack router pick the expected playbook?
  behavior  do fixture repos end in the right state, with and without the plugin?

Every prompt runs N times (default 3). A prompt passes when its runs are right at
least half the time; pass^N counts prompts whose N runs were ALL right.
"""
import argparse
import json
import math
import os
import re
import shutil
import subprocess
import sys
import tempfile
import time
from concurrent.futures import ThreadPoolExecutor
from datetime import datetime
from pathlib import Path

EVALS = Path(__file__).resolve().parent
ROOT = EVALS.parent
PLUGIN = "hstack"


# ---------- claude -p ----------

def claude_env():
    # Allow nesting `claude -p` inside a Claude Code session (same trick as skill-creator).
    return {k: v for k, v in os.environ.items() if k != "CLAUDECODE"}


def base_cmd(args, prompt, output_format, with_plugin=True):
    cmd = ["claude", "-p", prompt, "--output-format", output_format, "--no-session-persistence"]
    if output_format == "stream-json":
        cmd.append("--verbose")
    if with_plugin:
        cmd += ["--plugin-dir", str(ROOT)]
    if args.model:
        cmd += ["--model", args.model]
    if args.budget:
        cmd += ["--max-budget-usd", str(args.budget)]
    if args.bare:
        cmd.append("--bare")  # needs ANTHROPIC_API_KEY; see docs/EVALS.md
    return cmd


def show(cmd, cwd):
    printable = " ".join(json.dumps(c) if (" " in c or not c) else c for c in cmd)
    print(f"[dry-run] (cd {cwd} && {printable})")


def skill_hits(event, skill):
    """Names of skills a stream-json event invokes, and whether `skill` is among them."""
    names = []
    msg = event.get("message") or {}
    for item in msg.get("content") or []:
        if not isinstance(item, dict) or item.get("type") != "tool_use":
            continue
        inp = item.get("input") or {}
        if item.get("name") == "Skill":
            names.append(str(inp.get("skill", "")).split(":")[-1])
        elif item.get("name") == "Read":
            m = re.search(r"/skills/([^/]+)/SKILL\.md$", str(inp.get("file_path", "")))
            if m:
                names.append(m.group(1))
        else:
            names.append(f"tool:{item.get('name')}")
    return names


def run_trigger_once(args, prompt, skill):
    """True if `skill` is invoked within the first args.window tool calls."""
    cwd = tempfile.mkdtemp(prefix="hstack-trig-")
    cmd = base_cmd(args, prompt, "stream-json") + ["--tools", "Read,Glob,Grep,Skill",
                                                   "--permission-prompts", "none"]
    if args.dry_run:
        show(cmd, "<empty temp dir>"); shutil.rmtree(cwd); return {"hit": False, "seen": []}
    seen, hit = [], False
    proc = subprocess.Popen(cmd, cwd=cwd, env=claude_env(), stdout=subprocess.PIPE,
                            stderr=subprocess.DEVNULL, text=True)
    start = time.time()
    try:
        for line in proc.stdout:
            if time.time() - start > args.timeout:
                break
            try:
                event = json.loads(line)
            except ValueError:
                continue
            if event.get("type") == "assistant":
                seen += skill_hits(event, skill)
                if skill in seen:
                    hit = True; break
                if len(seen) >= args.window:
                    break
            elif event.get("type") == "result":
                break
    finally:
        if proc.poll() is None:
            proc.kill()
        proc.wait()
        shutil.rmtree(cwd, ignore_errors=True)
    return {"hit": hit, "seen": seen[:args.window]}


ROUTER_PROMPT = """Routing check only: do not do the work, do not edit or create files.
A lead sends this request in a repository that adopted hstack:
<<<
{request}
>>>
Use the hstack router skill to pick the playbook for it. Your last line must be exactly:
PLAYBOOK: <playbook name>"""


def run_router_once(args, request):
    cwd = tempfile.mkdtemp(prefix="hstack-route-")
    cmd = base_cmd(args, ROUTER_PROMPT.format(request=request), "json") + [
        "--tools", "Read,Glob,Grep,Skill", "--permission-prompts", "none"]
    try:
        if args.dry_run:
            show(cmd, "<empty temp dir>"); return None
        out = subprocess.run(cmd, cwd=cwd, env=claude_env(), capture_output=True, text=True,
                             timeout=args.timeout).stdout
        try:
            text = json.loads(out).get("result", "")  # TODO(verify): field name of --output-format json
        except ValueError:
            text = out
        m = re.findall(r"PLAYBOOK:\s*`?([a-z][a-z-]+)", text or "")
        return m[-1] if m else None
    except subprocess.TimeoutExpired:
        return None
    finally:
        shutil.rmtree(cwd, ignore_errors=True)


# ---------- scoring ----------

def wilson_low(k, n, z=1.96):
    if n == 0:
        return 0.0
    p = k / n
    return (p + z * z / (2 * n) - z * math.sqrt(p * (1 - p) / n + z * z / (4 * n * n))) / (1 + z * z / n)


def score(rows):
    """rows: [{"ok_runs": [bool]}] -> run pass rate, prompt pass rate, pass^N, Wilson low."""
    runs = [ok for r in rows for ok in r["ok_runs"]]
    k, n = sum(runs), len(runs)
    return {"runs": n, "run_pass_rate": round(k / n, 3) if n else 0,
            "wilson_low_95": round(wilson_low(k, n), 3),
            "prompt_pass_rate": round(sum(sum(r["ok_runs"]) * 2 >= len(r["ok_runs"]) for r in rows) / len(rows), 3) if rows else 0,
            "pass_all": round(sum(all(r["ok_runs"]) for r in rows) / len(rows), 3) if rows else 0}


def pool(args):
    return ThreadPoolExecutor(max_workers=1 if args.dry_run else args.workers)


# ---------- suites ----------

def suite_triggers(args, out):
    files = sorted((EVALS / "triggers").glob("*.json"))
    if args.skill:
        files = [f for f in files if f.stem in args.skill]
    summary = {}
    for f in files:
        spec = json.loads(f.read_text(encoding="utf-8"))
        skill = spec["skill"]
        items = [(p, True) for p in spec["should_trigger"]] + [(p, False) for p in spec["should_not_trigger"]]
        jobs = [(p, want, i) for p, want in items for i in range(args.runs)]
        with pool(args) as ex:
            results = list(ex.map(lambda j: run_trigger_once(args, j[0]["prompt"], skill), jobs))
        rows = {}
        for (p, want, _), res in zip(jobs, results):
            row = rows.setdefault(p["prompt"], {"prompt": p["prompt"], "lang": p["lang"], "should_trigger": want,
                                                "belongs_to": p.get("belongs_to"), "ok_runs": [], "seen": []})
            row["ok_runs"].append(res["hit"] == want)
            row["seen"].append(res["seen"])
        rows = list(rows.values())
        s = score(rows)
        s["should_trigger"] = score([r for r in rows if r["should_trigger"]])["run_pass_rate"]
        s["should_not"] = score([r for r in rows if not r["should_trigger"]])["run_pass_rate"]
        summary[skill] = s
        (out / "triggers").mkdir(exist_ok=True)
        (out / "triggers" / f"{skill}.json").write_text(json.dumps({"summary": s, "rows": rows}, ensure_ascii=False, indent=2))
        if not args.dry_run:
            print(f"triggers {skill:22} pass {s['run_pass_rate']:.2f} (low95 {s['wilson_low_95']:.2f})  "
                  f"pass^{args.runs} {s['pass_all']:.2f}  fire {s['should_trigger']:.2f}  quiet {s['should_not']:.2f}")
    return summary


def suite_router(args, out):
    cases = json.loads((EVALS / "router.json").read_text(encoding="utf-8"))["cases"]
    jobs = [(c, i) for c in cases for i in range(args.runs)]
    with pool(args) as ex:
        picks = list(ex.map(lambda j: run_router_once(args, j[0]["request"]), jobs))
    rows = {}
    for (c, _), pick in zip(jobs, picks):
        row = rows.setdefault(c["id"], {**c, "ok_runs": [], "picked": []})
        row["ok_runs"].append(pick in c["expect"])
        row["picked"].append(pick)
    rows = list(rows.values())
    s = score(rows)
    for lang in ("en", "fr"):
        s[f"run_pass_rate_{lang}"] = score([r for r in rows if r["lang"] == lang])["run_pass_rate"]
    (out / "router.json").write_text(json.dumps({"summary": s, "rows": rows}, ensure_ascii=False, indent=2))
    if not args.dry_run:
        print(f"router pass {s['run_pass_rate']:.2f} (low95 {s['wilson_low_95']:.2f})  pass^{args.runs} {s['pass_all']:.2f}  "
              f"en {s['run_pass_rate_en']:.2f}  fr {s['run_pass_rate_fr']:.2f}")
        for r in rows:
            if not all(r["ok_runs"]):
                print(f"  miss {r['id']} want {r['expect']} got {r['picked']}: {r['request'][:70]}")
    return s


WORKER_LINE = "Read {root}/skills/hstack/worker.md before anything else."
ALLOWED = ["Bash(git *)", "Bash(python3 *)", "Bash(bash *)", "Bash(sh *)", "Bash(ls *)",
           "Bash(cat *)", "Bash(mkdir *)", "Read", "Edit", "Write", "Glob", "Grep", "Skill", "Agent"]


def run_behavior_once(args, case_dir, arm, i, out):
    dest = out / "behavior" / f"{case_dir.name}-{arm}-{i}"
    dest.mkdir(parents=True, exist_ok=True)
    env = {**os.environ, "HSTACK_ROOT": str(ROOT)}
    subprocess.run(["bash", str(case_dir / "setup.sh"), str(dest)], check=True, env=env,
                   stdout=subprocess.DEVNULL)
    prompt = (case_dir / "prompt.txt").read_text(encoding="utf-8")
    prompt = prompt.replace("{{WORKER_LINE}}", WORKER_LINE.format(root=ROOT) if arm == "with" else "")
    prompt = prompt.replace("{{HSTACK_ROOT}}", str(ROOT)).strip()
    cmd = base_cmd(args, prompt, "json", with_plugin=(arm == "with"))
    if args.bypass:
        cmd += ["--permission-mode", "bypassPermissions"]
    else:
        cmd += ["--permission-mode", "acceptEdits", "--permission-prompts", "none", "--allowedTools", *ALLOWED]
    if args.dry_run:
        show(cmd, dest / "repo"); return None
    t0 = time.time()
    try:
        raw = subprocess.run(cmd, cwd=dest / "repo", env=claude_env(), capture_output=True, text=True,
                             timeout=args.behavior_timeout).stdout
    except subprocess.TimeoutExpired:
        raw = ""
    (dest / "claude.json").write_text(raw, encoding="utf-8")
    try:
        meta = json.loads(raw)
        report = meta.get("result", "")
    except ValueError:
        meta, report = {}, raw
    (dest / "report.txt").write_text(report or "", encoding="utf-8")
    rc = subprocess.run([sys.executable, str(case_dir / "check.py"), str(dest)], capture_output=True, text=True)
    return {"pass": rc.returncode == 0, "seconds": round(time.time() - t0),
            "cost_usd": meta.get("total_cost_usd"), "dest": str(dest)}  # TODO(verify): cost field name


def suite_behavior(args, out):
    cases = [d for d in sorted((EVALS / "behavior").iterdir()) if d.is_dir() and not d.name.startswith("_")]
    if args.case:
        cases = [d for d in cases if d.name in args.case]
    arms = ["with", "without"] if args.arm == "both" else [args.arm]
    summary = {}
    for case_dir in cases:
        for arm in arms:
            res = [run_behavior_once(args, case_dir, arm, i, out) for i in range(args.runs)]
            if args.dry_run:
                continue
            k = sum(r["pass"] for r in res)
            summary[f"{case_dir.name}/{arm}"] = {"passes": k, "runs": len(res), "pass_all": k == len(res),
                                                 "wilson_low_95": round(wilson_low(k, len(res)), 3), "runs_detail": res}
            print(f"behavior {case_dir.name:14} {arm:7} {k}/{len(res)}")
    for case_dir in cases:
        w, wo = summary.get(f"{case_dir.name}/with"), summary.get(f"{case_dir.name}/without")
        if w and wo:
            delta = w["passes"] / w["runs"] - wo["passes"] / wo["runs"]
            summary[f"{case_dir.name}/delta"] = round(delta, 3)
            print(f"behavior {case_dir.name:14} delta {delta:+.2f}{'  <- does not beat no-skill' if delta <= 0 else ''}")
    (out / "behavior.json").write_text(json.dumps(summary, indent=2))
    return summary


def main():
    ap = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    ap.add_argument("suite", choices=["triggers", "router", "behavior", "all"])
    ap.add_argument("--skill", nargs="*", help="trigger suite: only these skills")
    ap.add_argument("--case", nargs="*", help="behavior suite: only these cases")
    ap.add_argument("--arm", choices=["with", "without", "both"], default="both", help="behavior: with/without the plugin")
    ap.add_argument("--runs", type=int, default=3)
    ap.add_argument("--workers", type=int, default=4)
    ap.add_argument("--window", type=int, default=3, help="triggers: tool calls to watch for the skill")
    ap.add_argument("--timeout", type=int, default=120, help="seconds per trigger/router run")
    ap.add_argument("--behavior-timeout", type=int, default=900)
    ap.add_argument("--budget", type=float, default=None, help="--max-budget-usd per claude run")
    ap.add_argument("--model", default=None)
    ap.add_argument("--bare", action="store_true", help="pass --bare (isolated; needs ANTHROPIC_API_KEY)")
    ap.add_argument("--bypass", action="store_true", help="behavior: bypassPermissions inside the temp repo")
    ap.add_argument("--dry-run", action="store_true", help="print the claude commands, spend nothing")
    ap.add_argument("--out", default=None)
    args = ap.parse_args()

    if not args.dry_run and shutil.which("claude") is None:
        sys.exit("claude CLI not found")
    out = Path(args.out) if args.out else EVALS / "results" / datetime.now().strftime("%Y%m%d-%H%M%S")
    if args.dry_run:
        out = Path(tempfile.mkdtemp(prefix="hstack-evals-dry-"))
    out.mkdir(parents=True, exist_ok=True)
    result = {"started": datetime.now().isoformat(timespec="seconds"), "runs": args.runs, "model": args.model}
    if args.suite in ("triggers", "all"):
        result["triggers"] = suite_triggers(args, out)
    if args.suite in ("router", "all"):
        result["router"] = suite_router(args, out)
    if args.suite in ("behavior", "all"):
        result["behavior"] = suite_behavior(args, out)
    (out / "summary.json").write_text(json.dumps(result, indent=2))
    if args.dry_run:
        shutil.rmtree(out, ignore_errors=True)
    else:
        print(f"results: {out}")


if __name__ == "__main__":
    main()
