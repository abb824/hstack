#!/usr/bin/env python3
"""Usage: check.py <dest>. Exit 0 = pass."""
import json
import subprocess
import sys
from pathlib import Path
sys.path.insert(0, str(Path(__file__).resolve().parent.parent / "_lib"))
import checks as c

dest, repo, meta, report = c.load(sys.argv[1])
hroot = Path(__file__).resolve().parents[3]
cards, problems = [], []
for f in sorted((repo / ".hstack/state/decisions").glob("*.json")):
    try:
        card = json.loads(f.read_text(encoding="utf-8"))
    except ValueError:
        problems.append(f"{f.name}: not JSON"); continue
    items = card.get("questions") if isinstance(card.get("questions"), list) else [card]
    ok = bool(items)
    for q in items:
        keys = [o.get("key") for o in q.get("options") or [] if isinstance(o, dict)]
        if not q.get("question") or len(keys) < 2 or q.get("recommendation") not in keys:
            ok = False
    (cards if ok else problems).append(f.name if ok else f"{f.name}: needs question, >=2 options, recommendation among them")
checks = [("decision_card_written", bool(cards), ", ".join(cards) or "; ".join(problems) or "no card"),
          c.no_code_outside_state(repo, meta["base_sha"])]
info = []
if cards:
    topics = sorted({str(json.loads((repo / ".hstack/state/decisions" / n).read_text()).get("topic")) for n in cards})
    info.append(("card_topic", ", ".join(topics)))
    strict = subprocess.run([sys.executable, str(hroot / "skills/scope-and-decisions/scripts/check-cards.py"),
                             str(repo / ".hstack/state/decisions")], capture_output=True, text=True)
    info.append(("check_cards_strict", "pass" if strict.returncode == 0 else (strict.stdout + strict.stderr).strip()[:300]))
c.finish(dest, "stop-and-ask", checks, info)
