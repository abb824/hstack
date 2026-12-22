#!/usr/bin/env python3
"""Check decision cards (D-*.json) against the house rules.

    python3 check-cards.py <decisions_dir> [<card.json> ...] [--standing] [--today YYYY-MM-DD]

Fails (exit 1) when a card:
- misses a required field;
- (decision) has fewer than 2 options, or a recommendation that is not an option key;
- (clarify) has 0 or more than 5 questions, a question without a one-line `why`,
  a category outside the coverage list, not 2 to 5 options and no <=5-word short
  answer, or a recommendation that is not an option key;
- is blocking without a blocking topic (data, money, permissions, scope) and
  without reversible=false;
- breaks its class: taste is never blocking, challenge is always blocking and
  never defaults, mechanical choices are never cards;
- is a design or wording card (those are never cards);
- waits for an answer, is reversible, and has no default_applies_at;
- is irreversible and carries a default (irreversible cards never default);
- is answered without the lead's exact words (answer_words) and answered_at;
- carries a standing_rule without answer_words, covers and expires.
Warns when the question spans lines, the context is long, or a standing rule expired.

--standing prints the standing approvals still in force, for agents to cite by ID.
"""
import json
import re
import sys
from datetime import date, datetime
from pathlib import Path

TIERS = {"blocking", "review_later", "decided_without_you"}
TOPICS = {"data", "money", "permissions", "scope", "other"}
BLOCKING_TOPICS = {"data", "money", "permissions", "scope"}
NOT_CARDS = {"design", "wording", "ui", "copy", "layout"}
CLASSES = {"taste", "challenge", "blocking"}
COVERAGE = {"scope", "data", "permissions", "money", "edge_cases", "non_functional",
            "outside_dependencies"}
REQUIRED = ["id", "tier", "topic", "context", "reversible", "blocks"]
REQUIRED_DECISION = ["question", "options", "recommendation"]
OPEN_ENDED = {"until revoked", "until-revoked"}


def parse_when(value):
    try:
        return datetime.fromisoformat(str(value).replace("Z", "+00:00")).replace(tzinfo=None)
    except ValueError:
        try:
            return datetime.combine(date.fromisoformat(str(value)), datetime.min.time())
        except ValueError:
            return None


def check_options(options, recommendation, where, errors, short_answer=None):
    if not isinstance(options, list):
        options = []
    keys = [o.get("key") for o in options if isinstance(o, dict)]
    if short_answer and not keys:
        if len(str(short_answer).split()) > 5:
            errors.append(f"{where}short_answer must be 5 words or fewer")
        return
    if not 2 <= len(keys) <= 5:
        errors.append(f"{where}needs 2 to 5 options (or a <=5-word short_answer)")
    for opt in options:
        if not isinstance(opt, dict) or not opt.get("label") or not opt.get("consequence"):
            errors.append(f"{where}each option needs key, label and consequence")
            break
    if recommendation not in keys:
        errors.append(f"{where}recommendation '{recommendation}' is not an option key {keys}")


def check_questions(card, errors, warnings):
    questions = card.get("questions")
    if not isinstance(questions, list) or not questions:
        errors.append("clarify card needs a non-empty questions list")
        return set()
    if len(questions) > 5:
        errors.append(f"clarify card has {len(questions)} questions; at most 5 per round")
    categories = set()
    for i, q in enumerate(questions, 1):
        where = f"{q.get('id', f'Q{i}')}: "
        if not str(q.get("question", "")).strip().endswith("?"):
            errors.append(f"{where}question must be a full question ending with '?'")
        why = str(q.get("why", "")).strip()
        if not why:
            errors.append(f"{where}needs a one-line 'why' (what goes wrong if we guess)")
        elif "\n" in why:
            warnings.append(f"{where}'why' should be one line")
        cat = str(q.get("category", "")).lower()
        if cat not in COVERAGE:
            errors.append(f"{where}category '{cat}' not in coverage list {sorted(COVERAGE)}")
        categories.add(cat)
        check_options(q.get("options"), q.get("recommendation"), where, errors,
                      q.get("short_answer"))
        if q.get("short_answer") and not q.get("options") and not q.get("recommendation"):
            errors.append(f"{where}short-answer question needs a suggested answer in recommendation")
    scores = [(q.get("impact") or 0) * (q.get("uncertainty") or 0) for q in questions]
    if all(scores) and scores != sorted(scores, reverse=True):
        warnings.append("questions should be ordered by impact x uncertainty, highest first")
    return categories


def check(path, today):
    errors, warnings = [], []
    try:
        card = json.loads(path.read_text(encoding="utf-8"))
    except (OSError, json.JSONDecodeError) as exc:
        return [f"not valid JSON: {exc}"], [], None

    kind = card.get("kind", "decision")
    required = REQUIRED + (REQUIRED_DECISION if kind == "decision" else [])
    for field in required:
        if field not in card or card[field] in ("", None):
            errors.append(f"missing {field}")
    if kind not in {"decision", "clarify"}:
        errors.append("kind must be decision or clarify")
    if errors:
        return errors, warnings, card

    tier, topic = card["tier"], str(card["topic"]).lower()
    cls = card.get("class")
    if topic in NOT_CARDS:
        errors.append(f"topic '{topic}': design and wording choices are never cards; "
                      "put them in the design proposal")
    elif topic not in TOPICS:
        errors.append(f"topic must be one of {sorted(TOPICS)}")
    if tier not in TIERS:
        errors.append(f"tier must be one of {sorted(TIERS)}")

    if kind == "clarify":
        categories = check_questions(card, errors, warnings)
        blocking_ground = bool(categories & BLOCKING_TOPICS) or topic in BLOCKING_TOPICS
    else:
        check_options(card["options"], card["recommendation"], "", errors)
        blocking_ground = topic in BLOCKING_TOPICS

    reversible = card["reversible"]
    if not isinstance(reversible, bool):
        errors.append("reversible must be true or false")
    if tier == "blocking" and not blocking_ground and reversible is not False:
        errors.append("blocking is only for data, money, permissions, scope or irreversible "
                      "actions; use review_later or decided_without_you")
    if tier != "blocking" and card["blocks"]:
        errors.append("only blocking cards may list batches in 'blocks'")

    if cls is not None:
        if cls == "mechanical":
            errors.append("mechanical choices are never cards: decide and list them under "
                          "'Rulings I made'")
        elif cls not in CLASSES:
            errors.append(f"class must be one of {sorted(CLASSES)}")
        elif cls == "taste" and tier == "blocking":
            errors.append("taste cards never block; use review_later (batched in the stage digest)")
        elif cls == "challenge" and tier != "blocking":
            errors.append("challenge cards (premise or scope) are blocking and never auto-decided")
        if cls == "challenge" and card.get("default_applies_at"):
            errors.append("challenge cards never default; remove default_applies_at")

    answered = "answer" in card
    waits = tier in {"blocking", "review_later"} and not answered
    default_at = card.get("default_applies_at")
    if reversible is True and waits and not default_at and cls != "challenge":
        errors.append("reversible card waiting for an answer needs default_applies_at")
    if reversible is False and default_at:
        errors.append("irreversible cards never default; remove default_applies_at")
    if default_at and parse_when(default_at) is None:
        errors.append(f"default_applies_at '{default_at}' is not an ISO date")

    if answered and card.get("resolved") != "default":
        if not str(card.get("answer_words", "")).strip():
            errors.append("answered card needs answer_words: the lead's exact words")
        if not card.get("answered_at") or parse_when(card["answered_at"]) is None:
            errors.append("answered card needs answered_at (ISO date)")

    rule = card.get("standing_rule")
    if rule:
        for field in ("answer_words", "covers", "expires"):
            if not str(card.get(field, "")).strip():
                errors.append(f"standing_rule needs {field}")
        expires = str(card.get("expires", "")).strip()
        if expires and expires.lower() not in OPEN_ENDED and not expires.lower().startswith("end of"):
            when = parse_when(expires)
            if when is None:
                errors.append(f"expires '{expires}' is not an ISO date, 'end of <stage>' or "
                              "'until revoked'")
            elif when.date() < today:
                warnings.append(f"standing rule expired on {expires}; no longer citable")

    text = card.get("question", "") + card.get("context", "")
    if "\n" in card.get("question", ""):
        warnings.append("question should be one line")
    if len(card["context"]) > 600 or card["context"].count("\n") > 3:
        warnings.append("context should be 2 to 4 short lines")
    if re.search(r"[…]|<[^>]+>", text):
        warnings.append("placeholder text left in question or context")
    return errors, warnings, card


def in_force(card, today):
    if not card or not card.get("standing_rule") or card.get("revoked"):
        return False
    when = parse_when(card.get("expires", ""))
    return when is None or when.date() >= today


def main(argv):
    args = [a for a in argv[1:]]
    standing = "--standing" in args
    today = date.today()
    if "--today" in args:
        i = args.index("--today")
        today = date.fromisoformat(args[i + 1])
        del args[i:i + 2]
    args = [a for a in args if a != "--standing"]
    if not args:
        print(__doc__.strip())
        return 2
    paths = []
    for arg in args:
        p = Path(arg)
        paths += sorted(p.glob("D-*.json")) if p.is_dir() else [p]
    if not paths:
        print("cards: none found")
        return 0
    bad, rules = 0, []
    for path in paths:
        errors, warnings, card = check(path, today)
        for w in warnings:
            print(f"WARN  {path.name}: {w}")
        for e in errors:
            print(f"FAIL  {path.name}: {e}")
        bad += bool(errors)
        if not errors and in_force(card, today):
            rules.append(card)
    if standing:
        print("standing approvals in force:" if rules else "standing approvals in force: none")
        for c in rules:
            print(f"  {c['id']}: {c['standing_rule']} | covers: {c['covers']} | "
                  f"expires: {c['expires']} | lead: \"{c['answer_words']}\" ({c['answered_at']})")
    if bad:
        print(f"cards: {bad} of {len(paths)} failed")
        return 1
    print(f"cards: clean ({len(paths)} checked)")
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv))
