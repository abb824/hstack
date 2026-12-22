#!/usr/bin/env python3
"""Trace scope -> scenarios -> batches, and check frozen acceptance plans.
Deterministic, stdlib only: the plan -> build gate, and the check converge runs first.

    python3 coverage-check.py <state_dir> [--stage S1] [--batch B-03 ...]
        [--allow-unfrozen] [--id-pattern 'P-\\d+'] [--repo PATH]
    python3 coverage-check.py --freeze <state_dir>/acceptance/<batch> --by "<who + words>" [--card D-nnn]

Reads <state_dir>/scope.md, <state_dir>/acceptance/*/scenarios.md (+ FROZEN) and
<state_dir>/batches/*.json. Fails (exit 1) when:
- a batch has no scope ID, or cites an ID that scope.md does not define (or defers);
- a scope ID has no batch (whole-plan run only) or no scenario;
- a batch has no acceptance folder, or a scenario cites no scope ID / an unknown one;
- a scenario has no batch: its folder is not named after a batch and no card points to it;
- an acceptance folder is not frozen (unless --allow-unfrozen), its FROZEN has no
  freeze record, or the folder changed after its freeze (git SHA and/or sha256 digest).
Warns when a batch's scope ID is not cited in its own folder, or a scenario tests a
scope ID its batch does not carry (fine for regression scenarios).

Scope IDs are defined in scope.md by lines that start with the ID (as a bullet,
heading or table cell). Lines under a heading named Clarifications only cite IDs.
An item tagged [deferred], [dropped] or [out], or under an 'Out of scope' heading,
needs no batch and no scenario.

--freeze writes the folder's FROZEN record: date, who approved, the card, the commit
SHA when the folder is committed and clean, and a sha256 digest of its files.
"""
import argparse
import hashlib
import json
import re
import subprocess
import sys
from datetime import date
from pathlib import Path

DEFERRED_TAG = re.compile(r"\[(deferred|dropped|out)\]", re.I)
OUT_HEADING = re.compile(r"out of scope|deferred|dropped|hors (du )?p[ée]rim[èe]tre", re.I)
SCENARIO = re.compile(r"^\s*(?:[-*]\s*)?(?:\*\*)?(S-\d+)\b")


def git(repo, *args):
    return subprocess.run(["git", "-C", str(repo), *args], capture_output=True, text=True)


def digest(folder):
    h = hashlib.sha256()
    for f in sorted(p for p in folder.rglob("*") if p.is_file() and p.name != "FROZEN"):
        h.update(str(f.relative_to(folder)).encode() + b"\0" + f.read_bytes() + b"\0")
    return h.hexdigest()


def read_frozen(path):
    rec = {}
    for line in path.read_text(encoding="utf-8").splitlines():
        if ":" in line:
            k, v = line.split(":", 1)
            rec[k.strip().lower()] = v.strip()
    return rec


def repo_root(start):
    out = git(start, "rev-parse", "--show-toplevel")
    return Path(out.stdout.strip()) if out.returncode == 0 else None


def parse_scope(path, id_re):
    defined, deferred, stack = {}, set(), {}
    for line in path.read_text(encoding="utf-8").splitlines():
        h = re.match(r"^\s*(#{1,6})\s+(.*)$", line)
        if h and not id_re.match(h.group(2).lstrip("*` ")):
            level = len(h.group(1))
            stack = {k: v for k, v in stack.items() if k < level}
            stack[level] = h.group(2)
            continue
        heading = " / ".join(stack.values())
        if re.search(r"clarification", heading, re.I):
            continue
        m = re.match(rf"^\s*(?:[-*]\s+|#{{1,6}}\s+|\|\s*)?(?:\*\*|`)?({id_re.pattern})\b", line)
        if not m:
            continue
        sid = m.group(1)
        defined.setdefault(sid, line.strip())
        if DEFERRED_TAG.search(line) or OUT_HEADING.search(heading):
            deferred.add(sid)
    return defined, deferred


def parse_scenarios(path, id_re):
    """Return {scenario_id: [scope ids]} for one scenarios.md."""
    header_ids, scenarios, current = [], {}, None
    for line in path.read_text(encoding="utf-8").splitlines():
        if re.match(r"^\s*#{1,2}\s", line) and current:
            current = None  # a new section (e.g. the lead's card) ends the scenario
            continue
        m = SCENARIO.match(line)
        if m:
            current = m.group(1)
            scenarios[current] = {"explicit": [], "any": id_re.findall(line)}
            continue
        if current is None:
            if re.match(r"^\s*scope( ids)?\s*:", line, re.I):
                header_ids += id_re.findall(line)
            continue
        if re.match(r"^\s*scope( ids)?\s*:", line, re.I):
            scenarios[current]["explicit"] += id_re.findall(line)
    return {sid: (v["explicit"] or v["any"] or header_ids) for sid, v in scenarios.items()}


def freeze(folder, by, card):
    folder = Path(folder)
    if not (folder / "scenarios.md").is_file():
        sys.exit(f"coverage-check: {folder}/scenarios.md not found")
    if (folder / "FROZEN").exists():
        sys.exit(f"coverage-check: {folder} is already frozen")
    lines = [f"frozen_at: {date.today().isoformat()}", f"approved_by: {by}"]
    if card:
        lines.append(f"card: {card}")
    root = repo_root(folder)
    if root:
        rel = folder.resolve().relative_to(root.resolve())
        tracked = git(root, "ls-files", "--", str(rel)).stdout.strip()
        dirty = git(root, "status", "--porcelain", "--", str(rel)).stdout.strip()
        if tracked and not dirty:
            lines.append(f"sha: {git(root, 'rev-parse', 'HEAD').stdout.strip()}")
    lines.append(f"sha256: {digest(folder)}")
    (folder / "FROZEN").write_text("\n".join(lines) + "\n", encoding="utf-8")
    print("\n".join(lines))
    return 0


def check_frozen(folder, root, fails, allow_unfrozen):
    frozen = folder / "FROZEN"
    name = folder.name
    if not frozen.exists():
        if not allow_unfrozen:
            fails.append(f"acceptance/{name}: not frozen (no FROZEN); the worker may not start")
        return
    rec = read_frozen(frozen)
    if not rec.get("sha") and not rec.get("sha256"):
        fails.append(f"acceptance/{name}: FROZEN has no freeze record (sha or sha256); "
                     "re-freeze with --freeze")
        return
    if rec.get("sha256") and rec["sha256"] != digest(folder):
        fails.append(f"acceptance/{name}: changed after freeze (sha256 differs); "
                     "a frozen plan changes only through an approved card")
    sha = rec.get("sha")
    if sha:
        if root is None or git(root, "cat-file", "-e", f"{sha}^{{commit}}").returncode != 0:
            fails.append(f"acceptance/{name}: freeze sha {sha[:12]} is not a commit here")
            return
        rel = str(folder.resolve().relative_to(root.resolve()))
        at_sha = git(root, "ls-tree", "-r", "--name-only", sha, "--", rel).stdout.split()
        if not [p for p in at_sha if not p.endswith("/FROZEN")]:
            fails.append(f"acceptance/{name}: not committed at freeze sha {sha[:12]}")
            return
        diff = git(root, "diff", "--name-only", sha, "--", rel, f":(exclude){rel}/FROZEN")
        new = git(root, "ls-files", "--others", "--exclude-standard", "--", rel)
        changed = [p for p in diff.stdout.split() + new.stdout.split() if not p.endswith("/FROZEN")]
        if changed:
            fails.append(f"acceptance/{name}: changed after freeze sha {sha[:12]}: "
                         f"{', '.join(changed[:3])}")


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("state_dir", nargs="?")
    ap.add_argument("--stage")
    ap.add_argument("--batch", action="append", default=[])
    ap.add_argument("--allow-unfrozen", action="store_true")
    ap.add_argument("--id-pattern", default=r"P-\d+")
    ap.add_argument("--repo")
    ap.add_argument("--freeze")
    ap.add_argument("--by")
    ap.add_argument("--card")
    args = ap.parse_args()
    if args.freeze:
        if not args.by:
            sys.exit("coverage-check: --freeze needs --by '<who approved + their words>'")
        return freeze(args.freeze, args.by, args.card)
    if not args.state_dir:
        print(__doc__.strip())
        return 2

    state = Path(args.state_dir)
    id_re = re.compile(rf"(?<![\w-])(?:{args.id_pattern})(?!\w)")
    fails, warns = [], []

    scope_path = state / "scope.md"
    if not scope_path.is_file():
        print(f"FAIL  {scope_path} not found")
        print("coverage: FAIL")
        return 1
    defined, deferred = parse_scope(scope_path, id_re)
    active = set(defined) - deferred

    cards = {}
    for path in sorted((state / "batches").glob("*.json")):
        try:
            card = json.loads(path.read_text(encoding="utf-8"))
            cards[card["id"]] = card
        except (json.JSONDecodeError, KeyError) as exc:
            fails.append(f"batches/{path.name}: unreadable ({exc})")
    whole = not args.stage and not args.batch
    checked = {b for b, c in cards.items()
               if whole or c.get("stage") == args.stage or b in args.batch}
    if not whole and not checked:
        fails.append(f"no batch matches stage {args.stage!r} / {args.batch}")

    # Acceptance folders and which batches own them.
    acc = state / "acceptance"
    folders = {p.name: p for p in sorted(acc.iterdir()) if p.is_dir()} if acc.is_dir() else {}
    owners = {name: set() for name in folders}
    batch_folder = {}
    for bid, card in cards.items():
        pointer = str(card.get("scenarios") or "").rstrip("/")
        target = Path(pointer).name if pointer else bid
        if target not in folders and bid in folders:
            target = bid
        if target in folders:
            owners[target].add(bid)
            batch_folder[bid] = target

    scen = {}  # folder -> {S-id: [scope ids]}
    for name, folder in folders.items():
        f = folder / "scenarios.md"
        scen[name] = parse_scenarios(f, id_re) if f.is_file() else {}

    root = Path(args.repo) if args.repo else repo_root(state)
    cited = {}  # scope id -> set of "folder/S-xx"
    for name, scenarios in scen.items():
        in_play = whole or owners[name] & checked
        if not in_play:
            continue
        if not owners[name]:
            for sid in scenarios or {"(folder)": []}:
                fails.append(f"acceptance/{name}/{sid}: scenario has no batch "
                             "(no card named or pointing to this folder)")
        if not scenarios:
            fails.append(f"acceptance/{name}: no scenarios found in scenarios.md")
        batch_ids = set().union(*(set(cards[b]["scope_ids"]) for b in owners[name])) if owners[name] else set()
        for sid, ids in scenarios.items():
            if not ids:
                fails.append(f"acceptance/{name}/{sid}: cites no scope ID")
            for pid in ids:
                if pid not in defined:
                    fails.append(f"acceptance/{name}/{sid}: cites {pid}, not defined in scope.md")
                cited.setdefault(pid, set()).add(f"{name}/{sid}")
                if owners[name] and pid not in batch_ids:
                    warns.append(f"acceptance/{name}/{sid}: tests {pid}, which its batch "
                                 f"{sorted(owners[name])} does not carry (ok for a regression)")
        check_frozen(folders[name], root, fails, args.allow_unfrozen)

    for bid in sorted(checked):
        ids = cards[bid].get("scope_ids") or []
        if not ids:
            fails.append(f"{bid}: batch has no scope ID")
        for pid in ids:
            if pid not in defined:
                fails.append(f"{bid}: scope ID {pid} is not defined in scope.md")
            elif pid in deferred:
                fails.append(f"{bid}: scope ID {pid} is deferred or out of scope in scope.md")
        if bid not in batch_folder:
            fails.append(f"{bid}: no acceptance folder (acceptance/{bid}/ or its 'scenarios' pointer)")
        else:
            own = {p for s in scen[batch_folder[bid]].values() for p in s}
            for pid in ids:
                if pid in defined and pid not in own:
                    warns.append(f"{bid}: {pid} is not cited by any scenario in "
                                 f"acceptance/{batch_folder[bid]}")

    in_batches = {p for b in checked for p in cards[b].get("scope_ids") or []}
    targets = active if whole else (in_batches & active)
    for pid in sorted(targets):
        if whole and not any(pid in (c.get("scope_ids") or []) for c in cards.values()):
            fails.append(f"{pid}: scope ID has no batch ({defined[pid][:60]})")
        if pid not in cited:
            fails.append(f"{pid}: scope ID has no scenario")

    for w in warns:
        print(f"WARN  {w}")
    for f in fails:
        print(f"FAIL  {f}")
    n_scen = sum(len(s) for n, s in scen.items() if whole or owners[n] & checked)
    label = "all stages" if whole else (f"stage {args.stage}" if args.stage else ",".join(args.batch))
    print(f"coverage: {'FAIL' if fails else 'PASS'} ({label}: {len(targets)} scope IDs, "
          f"{n_scen} scenarios, {len(checked)} batches)")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
