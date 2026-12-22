#!/usr/bin/env python3
"""Turn convergence findings into NEW batch cards, append-only.

    python3 append-findings.py <state_dir> <findings.json | -> [--repo PATH] [--dry-run]

Reads the assessor's findings (format: ../references/assessor-brief.md). Validates
every finding, then, only if there is remaining work:
- writes one new card per group in <state_dir>/batches/<next id>.json (status planned,
  origin converge@<sha>), never touching an existing card;
- appends one '## Convergence <date> @<sha>' section to <state_dir>/plan.md.
Writes nothing when no finding needs work (prints CONVERGED). Never edits scope.md,
acceptance folders or code. 'unrequested' findings are listed, not turned into
batches: they go to scope-and-decisions.

Fails (exit 1, nothing written) when a finding has an unknown gap type, no source,
no evidence, a source that does not exist (scope ID not in scope.md, scenario not in
a frozen folder, unknown batch), evidence paths missing at the SHA, or work findings
without files to change. Exit 0 with CONVERGED or APPENDED.
"""
import argparse
import json
import re
import subprocess
import sys
from datetime import date
from pathlib import Path

GAPS = {"missing", "partial", "contradicts", "unrequested"}
WORK = {"missing", "partial", "contradicts"}
SEVERITIES = {"blocking", "normal"}


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("state_dir")
    ap.add_argument("findings")
    ap.add_argument("--repo", default=".")
    ap.add_argument("--dry-run", action="store_true")
    args = ap.parse_args()
    state = Path(args.state_dir)
    raw = sys.stdin.read() if args.findings == "-" else Path(args.findings).read_text(encoding="utf-8")
    data = json.loads(raw)
    sha = str(data.get("sha") or "")
    findings = data.get("findings") or []
    fails = []

    if not sha or git(args.repo, "cat-file", "-e", f"{sha}^{{commit}}").returncode != 0:
        fails.append(f"sha '{sha}' is not a commit in {args.repo}")
    scope_text = (state / "scope.md").read_text(encoding="utf-8") if (state / "scope.md").is_file() else ""
    cards = {}
    for p in sorted((state / "batches").glob("*.json")):
        c = json.loads(p.read_text(encoding="utf-8"))
        cards[c["id"]] = c
    checked = data.get("checked") or {}
    if not checked.get("scope_ids") or not checked.get("scenarios"):
        fails.append("findings must report what was checked: checked.scope_ids and checked.scenarios "
                     "(counts); a silent assessor is not a converged one")

    for f in findings:
        fid = f.get("id", "?")
        gap = f.get("gap")
        if gap not in GAPS:
            fails.append(f"{fid}: gap must be one of {sorted(GAPS)}")
        if f.get("severity", "normal") not in SEVERITIES:
            fails.append(f"{fid}: severity must be blocking or normal")
        src = str(f.get("source") or "")
        if not src:
            fails.append(f"{fid}: no source (scope ID, <batch>/S-nn, or batch interface)")
        elif "/" in src:
            folder, sid = src.split("/", 1)
            scen = state / "acceptance" / folder / "scenarios.md"
            if not (state / "acceptance" / folder / "FROZEN").exists():
                fails.append(f"{fid}: source {src}: acceptance/{folder} is not frozen")
            elif not re.search(rf"^\s*(?:[-*]\s*)?(?:\*\*)?{re.escape(sid)}\b",
                               scen.read_text(encoding="utf-8"), re.M):
                fails.append(f"{fid}: source {src} not found in {scen}")
        elif src in cards:
            pass
        elif not re.search(rf"(?<![\w-]){re.escape(src)}(?!\w)", scope_text):
            fails.append(f"{fid}: source {src} is not in scope.md or the batch cards")
        evidence = str(f.get("evidence") or "")
        if not evidence:
            fails.append(f"{fid}: no evidence (path:line at the SHA, or what was searched)")
        if gap in {"partial", "contradicts", "unrequested"} and sha:
            for path in re.findall(r"([\w./-]+\.\w+)(?::\d+)?", evidence):
                if "/" in path and git(args.repo, "cat-file", "-e", f"{sha}:{path}").returncode != 0:
                    fails.append(f"{fid}: evidence path {path} does not exist at {sha[:12]}")
        if gap in WORK:
            files = f.get("files") or {}
            if not (files.get("create") or files.get("modify")):
                fails.append(f"{fid}: work finding needs files.create or files.modify")
            if not f.get("scope_ids"):
                fails.append(f"{fid}: work finding needs scope_ids")
            if f.get("from_batch") and f["from_batch"] not in cards:
                fails.append(f"{fid}: from_batch {f['from_batch']} is not a batch card")

    if fails:
        for line in fails:
            print(f"FAIL  {line}")
        print("converge: FAIL (nothing written)")
        return 1

    work = [f for f in findings if f.get("gap") in WORK]
    for f in findings:
        if f.get("gap") == "unrequested":
            print(f"UNREQUESTED  {f['id']}: {f.get('work') or f.get('evidence')} → scope-and-decisions")
    if not work:
        print(f"converge: CONVERGED at {sha[:12]} ({checked.get('scope_ids')} scope IDs, "
              f"{checked.get('scenarios')} scenarios checked; nothing written)")
        return 0

    nums = [int(m.group(2)) for b in cards if (m := re.match(r"^([A-Za-z]+-)(\d+)$", b))]
    prefix = next((re.match(r"^([A-Za-z]+-)", b).group(1) for b in cards if re.match(r"^[A-Za-z]+-\d", b)), "B-")
    width = max((len(re.sub(r"\D", "", b)) for b in cards), default=2)
    nxt = max(nums, default=0) + 1

    groups = {}
    for f in work:
        groups.setdefault(f.get("group") or f["id"], []).append(f)
    new_cards, lines = [], [f"\n## Convergence {date.today().isoformat()} @{sha[:12]}\n"]
    for key, members in groups.items():
        bid = f"{prefix}{nxt:0{width}d}"
        nxt += 1
        src = cards.get(members[0].get("from_batch") or "", {})
        files = {k: sorted({p for m in members for p in (m.get("files") or {}).get(k) or []})
                 for k in ("create", "modify", "test")}
        if not files["test"] and src:
            files["test"] = list((src.get("files") or {}).get("test") or [])
        seams, tags = list(src.get("seams") or []), list(src.get("risk_tags") or [])
        card = {
            "id": bid,
            "title": f"Converge: {key}",
            "goal": members[0].get("goal") or members[0].get("work") or key,
            "stage": src.get("stage") or members[0].get("stage") or "converge",
            "pilot": False,
            "tracer": False,
            "scope_ids": sorted({s for m in members for s in m.get("scope_ids") or []}),
            "depends_on": sorted({m["from_batch"] for m in members if m.get("from_batch")}),
            "owned": sorted({p for k in files for p in files[k]}),
            "files": files,
            "interfaces": members[0].get("interfaces") or {"consumes": [], "produces": []},
            "scenarios": src.get("scenarios") or members[0].get("scenarios") or "",
            "gate": src.get("gate") or members[0].get("gate") or {},
            "migrations": None,
            "seams": seams,
            "risk_tags": tags,
            "risk": "at-risk" if (seams or tags) else "normal",
            "out_of_scope": [],
            "status": "planned",
            "sha": None,
            "qa_verdict": None,
            "round": 0,
            "origin": f"converge@{sha}",
            "findings": [{k: m.get(k) for k in ("id", "gap", "severity", "source", "evidence", "work")}
                         for m in members],
        }
        new_cards.append(card)
        sev = "blocking" if any(m.get("severity") == "blocking" for m in members) else "normal"
        lines.append(f"### {bid} {card['goal']}  [converge, {sev}]")
        for m in members:
            lines.append(f"- {m['gap']} · {m['source']} · {m.get('work', '')} · evidence: {m['evidence']}")
        lines.append("")
    rows = [f"| {d} / {c['id']} | files of {d} | sequential ({d} → {c['id']}) |"
            for c in new_cards for d in c["depends_on"]]
    if rows:
        lines += ["### Pre-flight conflicts (convergence)", "| Batches | Shared | Decision |",
                  "|---|---|---|", *rows, ""]

    for c in new_cards:
        target = state / "batches" / f"{c['id']}.json"
        if target.exists():
            print(f"FAIL  {target} exists; converge never rewrites a card")
            print("converge: FAIL (nothing written)")
            return 1
    if args.dry_run:
        print("\n".join(lines))
        print(f"converge: WOULD APPEND {len(new_cards)} batch(es) (dry run)")
        return 0
    for c in new_cards:
        (state / "batches" / f"{c['id']}.json").write_text(json.dumps(c, indent=2, ensure_ascii=False) + "\n",
                                                          encoding="utf-8")
    with open(state / "plan.md", "a", encoding="utf-8") as fh:
        fh.write("\n".join(lines))
    print("\n".join(lines))
    print(f"converge: APPENDED {len(new_cards)} batch(es): {', '.join(c['id'] for c in new_cards)}")
    return 0


if __name__ == "__main__":
    sys.exit(main())
