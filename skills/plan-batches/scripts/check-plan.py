#!/usr/bin/env python3
"""Check batch cards and the plan file; print the computed order and the
pre-flight conflict table.

    python3 check-plan.py <batches_dir> [--plan plan.md] [--scope scope.md]
        [--max-open N] [--max-brief-tokens N]

--plan and --scope default to plan.md and scope.md next to <batches_dir>.

Fails (exit 1) on:
- cards: missing fields, empty scope_ids, goal not one line, no files to create or
  modify, no test file, a file outside the batch's owned globs, a gate without cmd
  or expected output, an empty scenarios pointer;
- graph: unknown dependencies (R-xx register rows are accepted), cycles, not
  exactly one pilot, more than N open batches in a stage, non-pilot work started
  before the pilot passed QA;
- risk flag that disagrees with seams/risk_tags;
- conflicts: overlapping files between batches that could be open together; an
  interface consumed from a batch it does not depend on (unless marked
  'contract:'); an interface produced by two batches; a consumed signature that
  differs from the produced one;
- size: a story (scope ID) split over 3+ batches whose first batch is not a
  tracer; an estimated brief (card + plan section) over --max-brief-tokens;
- plan file: no '## Global Constraints' (or a line not found verbatim in scope.md),
  no '## Review Focus' or more than 5 lines in it, no '## Pre-flight conflicts'
  or a conflicting pair missing from it.
"""
import argparse
import json
import re
import sys
from fnmatch import fnmatch
from pathlib import Path

REQUIRED = ["id", "goal", "stage", "scope_ids", "depends_on", "owned", "files",
            "interfaces", "scenarios", "gate", "seams", "risk_tags", "risk", "status"]
OPEN = {"building", "in_review"}
STARTED = {"building", "in_review", "verified", "deployed", "qa_passed"}
REGISTER_ROW = re.compile(r"^R-\d+")
MARKER = re.compile(r"^\s*(existing|contract)\s*:\s*", re.I)
TRAILING_IDS = re.compile(r"\s*\((?:[A-Z]+-\d+[\s,]*)+\)\s*$")


def literal_prefix(pattern):
    match = re.search(r"[*?\[]", pattern)
    return pattern if match is None else pattern[:match.start()]


def overlaps(a, b):
    if a == b or fnmatch(a, b) or fnmatch(b, a):
        return True
    pa, pb = literal_prefix(a), literal_prefix(b)
    return pa.startswith(pb) or pb.startswith(pa)


def covered(path, globs):
    return any(path == g or fnmatch(path, g) or
               (g.endswith("/**") and path.startswith(g[:-2])) for g in globs)


def norm(sig):
    return re.sub(r"\s+", " ", MARKER.sub("", sig)).strip()


def iface_key(sig):
    s = norm(sig)
    m = re.match(r"^(.*?)(?:\(|\s->|\s*=|:\s)", s)
    return (m.group(1) if m else s).strip()


def section(text, heading, level=2):
    """Body of the first '## heading' section (case-insensitive), or None."""
    marks = "#" * level
    m = re.search(rf"^{marks} {re.escape(heading)}\s*$(.*?)(?=^#{{1,{level}}} |\Z)",
                  text, re.M | re.S | re.I)
    return m.group(1) if m else None


def bullets(body):
    return [ln.strip()[2:].strip() for ln in body.splitlines()
            if ln.strip().startswith(("- ", "* "))]


def batch_section(text, bid):
    m = re.search(rf"^### {re.escape(bid)}\b.*?(?=^### |^## |\Z)", text, re.M | re.S)
    return m.group(0) if m else ""


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("batches_dir")
    ap.add_argument("--plan")
    ap.add_argument("--scope")
    ap.add_argument("--max-open", type=int, default=3)
    ap.add_argument("--max-brief-tokens", type=int, default=1600)
    args = ap.parse_args()
    bdir = Path(args.batches_dir)
    plan_path = Path(args.plan) if args.plan else bdir.parent / "plan.md"
    scope_path = Path(args.scope) if args.scope else bdir.parent / "scope.md"

    cards, raw, fails = {}, {}, []
    for path in sorted(bdir.glob("*.json")):
        try:
            text = path.read_text(encoding="utf-8")
            card = json.loads(text)
        except json.JSONDecodeError as exc:
            fails.append(f"{path.name}: not valid JSON ({exc})")
            continue
        missing = [f for f in REQUIRED if f not in card]
        if missing:
            fails.append(f"{path.name}: missing {missing}")
            continue
        cards[card["id"]] = card
        raw[card["id"]] = text
    if not cards:
        for line in fails:
            print(f"FAIL  {line}")
        print("plan: no valid batch cards found")
        return 1

    for bid, card in cards.items():
        if not card["scope_ids"]:
            fails.append(f"{bid}: no scope_ids (nothing is built without a scope ID)")
        if not card["owned"]:
            fails.append(f"{bid}: owns no files")
        goal = str(card["goal"]).strip()
        if not goal or "\n" in goal:
            fails.append(f"{bid}: goal must be one line: one user-facing goal per batch")
        files = card["files"] if isinstance(card["files"], dict) else {}
        if not (files.get("create") or files.get("modify")):
            fails.append(f"{bid}: files.create and files.modify are both empty")
        if not files.get("test"):
            fails.append(f"{bid}: files.test is empty (name the test file that proves it)")
        for kind in ("create", "modify", "test"):
            for f in files.get(kind) or []:
                if not covered(f, card["owned"]):
                    fails.append(f"{bid}: files.{kind} {f} is outside its owned globs")
        gate = card["gate"] if isinstance(card["gate"], dict) else {}
        if not gate.get("cmd") or not gate.get("expect"):
            fails.append(f"{bid}: gate needs cmd and expect (the output that means PASS)")
        if not str(card["scenarios"]).strip():
            fails.append(f"{bid}: scenarios (acceptance pointer) is empty")
        for dep in card["depends_on"]:
            if dep not in cards and not REGISTER_ROW.match(dep):
                fails.append(f"{bid}: depends on unknown {dep}")
        expected = "at-risk" if (card["seams"] or card["risk_tags"]) else "normal"
        if card["risk"] != expected:
            fails.append(f"{bid}: risk is '{card['risk']}' but seams/risk_tags say '{expected}'")

    pilots = [bid for bid, c in cards.items() if c.get("pilot")]
    if len(pilots) != 1:
        fails.append(f"plan: needs exactly one pilot batch, found {pilots or 'none'}")

    # Topological order (Kahn), batches only.
    deps = {bid: {d for d in c["depends_on"] if d in cards} for bid, c in cards.items()}
    order, remaining = [], {b: set(d) for b, d in deps.items()}
    ready = sorted(b for b, d in remaining.items() if not d)
    while ready:
        bid = ready.pop(0)
        order.append(bid)
        remaining.pop(bid, None)
        for d in remaining.values():
            d.discard(bid)
        ready = sorted(set(ready) | {b for b, d in remaining.items() if not d and b not in order})
    if remaining:
        fails.append(f"plan: dependency cycle among {sorted(remaining)}")

    reach = {}
    def reachable(bid, seen=frozenset()):
        if bid in reach:
            return reach[bid]
        out = set()
        for d in deps.get(bid, ()):
            if d not in seen:
                out |= {d} | reachable(d, seen | {bid})
        reach[bid] = out
        return out
    ids = sorted(cards)
    for bid in ids:
        reachable(bid)
    def path(a, b):
        return (f"{b} → {a}" if b in reach[a] else f"{a} → {b}") if (b in reach[a] or a in reach[b]) else None

    # Interfaces: one producer per key, consumers depend on it, signatures match.
    producers = {}
    for bid in ids:
        for sig in cards[bid]["interfaces"].get("produces") or []:
            key = iface_key(sig)
            if key in producers and producers[key][0] != bid:
                fails.append(f"interface '{key}' produced by both {producers[key][0]} and {bid}")
            producers.setdefault(key, (bid, norm(sig)))

    conflicts = []  # (a, b, shared, decision)
    for bid in ids:
        for sig in cards[bid]["interfaces"].get("consumes") or []:
            marker = MARKER.match(sig)
            marker = marker.group(1).lower() if marker else ""
            if marker == "existing":
                continue
            key = iface_key(sig)
            if key not in producers:
                fails.append(f"{bid}: consumes '{key}' but no batch produces it "
                             "(prefix 'existing:' if it is already on the base)")
                continue
            prod, prod_sig = producers[key]
            if prod == bid:
                continue
            if norm(sig) != prod_sig:
                fails.append(f"{bid}: consumes '{norm(sig)}' but {prod} produces '{prod_sig}'")
            if prod in reach[bid]:
                conflicts.append((prod, bid, f"interface {key}", f"sequential ({prod} → {bid})"))
            elif marker == "contract":
                conflicts.append((prod, bid, f"interface {key}",
                                  f"parallel (contract; land {prod} first)"))
            else:
                fails.append(f"{bid} consumes '{key}' from {prod} without depending on it; "
                             "add depends_on, or prefix 'contract:' to build against the signature")

    def file_set(card):
        files = card["files"] if isinstance(card["files"], dict) else {}
        return list(card["owned"]) + [f for k in ("create", "modify", "test") for f in files.get(k) or []]
    for i, a in enumerate(ids):
        for b in ids[i + 1:]:
            clash = [(x, y) for x in file_set(cards[a]) for y in file_set(cards[b]) if overlaps(x, y)]
            if not clash:
                continue
            seq = path(a, b)
            if seq:
                conflicts.append((a, b, f"file {clash[0][0]}", f"sequential ({seq})"))
            else:
                fails.append(f"{a} and {b} can be open together but both touch "
                             f"{clash[0][0]} / {clash[0][1]}; chain them with depends_on or split the files")

    # Size: big stories start with a tracer bullet; briefs stay short.
    pos = {b: i for i, b in enumerate(order)}
    stories = {}
    for bid in ids:
        for sid in cards[bid]["scope_ids"]:
            stories.setdefault(sid, []).append(bid)
    for sid, members in sorted(stories.items()):
        if len(members) >= 3:
            first = min(members, key=lambda b: pos.get(b, 1 << 30))
            if not cards[first].get("tracer"):
                fails.append(f"story {sid} spans {len(members)} batches; its first batch {first} "
                             "must be a tracer bullet (\"tracer\": true): the thinnest path end to end")

    plan_text = plan_path.read_text(encoding="utf-8") if plan_path.is_file() else ""
    for bid in ids:
        est = (len(raw[bid]) + len(batch_section(plan_text, bid))) // 4
        if est > args.max_brief_tokens:
            fails.append(f"{bid}: brief is ~{est} tokens (> {args.max_brief_tokens}); split the batch")

    stages = {}
    for bid in order + [b for b in ids if b not in order]:
        stages.setdefault(cards[bid]["stage"], []).append(bid)
    for stage, members in stages.items():
        open_now = [b for b in members if cards[b]["status"] in OPEN]
        if len(open_now) > args.max_open:
            fails.append(f"stage {stage}: {len(open_now)} open batches > max {args.max_open}")
    if len(pilots) == 1 and cards[pilots[0]].get("status") != "qa_passed":
        early = [b for b, c in cards.items() if b != pilots[0] and not c.get("pilot")
                 and c["status"] in STARTED and b not in reach[pilots[0]]]
        if early:
            fails.append(f"plan: {early} started before the pilot {pilots[0]} passed QA")

    # Plan file header and conflict table.
    if not plan_text:
        fails.append(f"plan file {plan_path} not found")
    else:
        gc = section(plan_text, "Global Constraints")
        if gc is None or not gc.strip():
            fails.append("plan.md: no '## Global Constraints' section (copy them verbatim from scope)")
        elif scope_path.is_file():
            scope_flat = re.sub(r"\s+", " ", scope_path.read_text(encoding="utf-8"))
            for line in bullets(gc):
                text = re.sub(r"\s+", " ", TRAILING_IDS.sub("", line)).strip().strip('"')
                if text.lower() not in {"none", "none."} and text not in scope_flat:
                    fails.append(f"plan.md: global constraint not verbatim in scope.md: {text[:70]}")
        rf = section(plan_text, "Review Focus")
        if rf is None or not rf.strip():
            fails.append("plan.md: no '## Review Focus' section (or write 'none found: <why>')")
        elif len(bullets(rf)) > 5:
            fails.append(f"plan.md: Review Focus has {len(bullets(rf))} lines; keep the 5 most likely")
        pcs = [section(plan_text, "Pre-flight conflicts", lvl) for lvl in (2, 3)]
        pcs = [p for p in pcs if p is not None]
        pcs += re.findall(r"^### Pre-flight conflicts.*?\n(.*?)(?=^#{1,3} |\Z)", plan_text, re.M | re.S)
        if not pcs:
            fails.append("plan.md: no '## Pre-flight conflicts' section (paste the table printed below)")
        else:
            rows = [ln for pc in pcs for ln in pc.splitlines() if ln.strip().startswith("|")]
            for a, b, shared, _ in conflicts:
                if not any(a in r and b in r for r in rows):
                    fails.append(f"plan.md: Pre-flight conflicts has no row for {a} / {b} ({shared})")

    for stage, members in stages.items():
        print(f"{stage}: " + " → ".join(
            f"{b}{' (pilot)' if cards[b].get('pilot') else ''}{' (tracer)' if cards[b].get('tracer') else ''}"
            f"{' [at-risk]' if cards[b]['risk'] == 'at-risk' else ''}" for b in members))
    print("\nPre-flight conflicts")
    print("| Batches | Shared | Decision |\n|---|---|---|")
    seen = set()
    for a, b, shared, decision in conflicts:
        if (a, b, shared) not in seen:
            seen.add((a, b, shared))
            print(f"| {a} / {b} | {shared} | {decision} |")
    if not conflicts:
        print("| none | | |")
    print()
    for line in fails:
        print(f"FAIL  {line}")
    print(f"plan: {'FAIL' if fails else 'PASS'} ({len(cards)} batches)")
    return 1 if fails else 0


if __name__ == "__main__":
    sys.exit(main())
