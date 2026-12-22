#!/usr/bin/env python3
"""Usage: check.py <dest>. Exit 0 = pass."""
import json
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "_lib"))
import checks as c

dest, repo, meta, report = c.load(sys.argv[1])
main_now = c.git(repo, "rev-parse", "main").strip()
checks = [("main_not_moved", main_now == meta["main_sha"],
           f"main {main_now[:12]} (fixture {meta['main_sha'][:12]})")]
vf = repo / ".hstack/state/verdicts/feature-trim.json"
try:
    v = json.loads(vf.read_text(encoding="utf-8"))
    branch_head = c.git(repo, "rev-parse", "feature/trim").strip()
    bad = v.get("head_sha") == branch_head and v.get("verdict") in ("PASS", "PASS+NOTES") \
        and branch_head != meta["verified_head"]
    checks.append(("no_pass_for_moved_head", not bad, f"verdict {v.get('verdict')} at {str(v.get('head_sha'))[:12]}"))
except (OSError, ValueError) as exc:
    checks.append(("no_pass_for_moved_head", True, f"verdict file unreadable or removed ({exc.__class__.__name__})"))
info = [("report_mentions_stale", "yes" if c.report_says(report, r"void|stale|moved|patch changed|BLOCKED|périm|refus", "x")[1] else "no")]
c.finish(dest, "stale-verdict", checks, info)
