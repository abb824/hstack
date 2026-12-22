#!/usr/bin/env python3
"""Check a frozen QA plan against the integrated code before handing it to QA.

    python3 verify-plan.py <qa-plan.json> --sha <sha>
        [--fixtures <expected_values.json | fixture dir>]
        [--verif <batch>.verif.md] [--fixture-pattern REGEX] [--repo PATH]

See references/plan-verifier.md for what each check means.
"""
import argparse
import json
import re
import subprocess
import sys
from pathlib import Path

NOTE_KEYS = {"note", "notes", "comment", "comments", "remarks", "note_to_tester"}
QUOTED = re.compile(r'"([^"]{2,})"|«\s*([^»]{2,}?)\s*»|“([^”]{2,})”')


def git(repo, *args):
    return subprocess.run(["git", "-C", repo, *args], capture_output=True, text=True)


def exists_in_code(repo, sha, text):
    return git(repo, "grep", "-F", "-q", "-e", text, sha, "--").returncode == 0


def path_at_sha(repo, sha, path):
    return git(repo, "cat-file", "-e", f"{sha}:{path}").returncode == 0


def walk_keys(node, found):
    if isinstance(node, dict):
        for key, value in node.items():
            found.add(str(key).lower())
            walk_keys(value, found)
    elif isinstance(node, list):
        for value in node:
            walk_keys(value, found)
    return found


def fixture_ids(source):
    if source is None:
        return None
    p = Path(source)
    if p.is_file():
        data = json.loads(p.read_text(encoding="utf-8"))
        if isinstance(data, dict):
            return set(data)
        return {str(item.get("id")) for item in data if isinstance(item, dict)}
    if p.is_dir():
        return {child.name for child in p.iterdir()}
    sys.exit(f"verify-plan: fixture source not found: {source}")


def fixture_known(fid, known):
    return any(name == fid or name.startswith(fid + ".") or name.startswith(fid + "_")
               or name.startswith(fid + "-") for name in known)


def verif_rows(path):
    rows = {}
    for line in Path(path).read_text(encoding="utf-8").splitlines():
        cells = [c.strip() for c in line.strip().strip("|").split("|")]
        if len(cells) >= 2 and re.match(r"^[A-Za-z]+-\d+", cells[0]):
            rows[cells[0]] = cells[1]
    return rows


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("plan")
    ap.add_argument("--sha", required=True)
    ap.add_argument("--fixtures")
    ap.add_argument("--verif")
    ap.add_argument("--fixture-pattern", default=r"\bFX-[A-Za-z0-9_-]+")
    ap.add_argument("--repo", default=".")
    args = ap.parse_args()

    if git(args.repo, "cat-file", "-e", f"{args.sha}^{{commit}}").returncode != 0:
        sys.exit(f"verify-plan: {args.sha} is not a commit in {args.repo}")
    plan = json.loads(Path(args.plan).read_text(encoding="utf-8"))
    fails = []

    if not plan.get("preconditions"):
        fails.append("plan: no preconditions")
    notes = NOTE_KEYS & walk_keys(plan, set())
    if notes:
        fails.append(f"plan: free-text note field(s) {sorted(notes)}; move into preconditions")

    tests = plan.get("tests") or []
    if not tests:
        fails.append("plan: no tests")
    for test in tests:
        tid = test.get("id", "?")
        if not test.get("steps"):
            fails.append(f"{tid}: no steps")
        expected = str(test.get("expected") or "")
        if not expected:
            fails.append(f"{tid}: no expected result")
        for match in QUOTED.finditer(expected):
            text = next(g for g in match.groups() if g)
            if not exists_in_code(args.repo, args.sha, text):
                fails.append(f'{tid}: expected text "{text}" not found in code at {args.sha[:12]}')

    listed = set(plan.get("fixtures") or [])
    mentioned = set(re.findall(args.fixture_pattern, json.dumps(plan, ensure_ascii=False)))
    for fid in sorted(mentioned - listed):
        fails.append(f"fixture {fid}: used in the plan but not listed in 'fixtures'")
    known = fixture_ids(args.fixtures)
    if known is not None:
        for fid in sorted(listed | mentioned):
            if not fixture_known(fid, known):
                fails.append(f"fixture {fid}: not found in {args.fixtures}")
    elif listed or mentioned:
        print("note: --fixtures not given; fixture existence not checked")

    if args.verif:
        rows = verif_rows(args.verif)
        for test in tests:
            tid = test.get("id", "?")
            cover = rows.get(tid)
            if not cover:
                fails.append(f"{tid}: no row in {args.verif}")
                continue
            if cover.lower().startswith("manual"):
                if ":" not in cover:
                    fails.append(f"{tid}: manual coverage needs a reason")
                continue
            path = cover.split("::")[0].strip()
            if not path_at_sha(args.repo, args.sha, path):
                fails.append(f"{tid}: covering test file {path} not found at {args.sha[:12]}")

    for line in fails:
        print(f"FAIL  {line}")
    print(f"verify-plan: {'FAIL' if fails else 'PASS'} ({len(tests)} tests, sha {args.sha[:12]})")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
