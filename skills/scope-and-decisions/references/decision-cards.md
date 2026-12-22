# Decision cards: rules and examples

Template: `templates/decision-card.json`. Checker: `scripts/check-cards.py`.
Clarifying questions use a `"kind": "clarify"` card: see `clarify.md`.

## Four classes of choice
| Class | What it is | What happens | Card |
|---|---|---|---|
| `mechanical` | one clear answer: a convention, an obvious default, a technical choice inside scope | decide now | none; one line in "Rulings I made" |
| `taste` | close options, an optional extra, a reviewer disagreement with no concrete harm | work goes on with the recommendation | `review_later`, in the stage digest |
| `challenge` | the premise or the scope itself looks wrong | the batches it names wait | `blocking`, topic `scope`, never a default |
| `blocking` | data, money, permissions, scope, irreversible, loosening a gate | the batches it names wait | `blocking` |

Restrict only for a concrete, named harm (data loss, money moved, access widened,
something sent or published, a secret exposed). "It might be better" is taste, not a
block. Set `class` on every card; the checker enforces the mapping above.

## What may block
A card is `blocking` only when its `topic` is `data`, `money`, `permissions` or `scope`,
or when `reversible` is `false`. Typical blocking questions:
- data model, record statuses and their lifecycle, what is stored vs computed;
- amounts, prices, fees, anything that moves money;
- who can see or do what (roles, sharing, invitations);
- anything outside the agreed scope ("needs agreement");
- conflicts between two batches or stages that only the lead can arbitrate;
- an irreversible action: production data, external messages, deleting, publishing;
- loosening a gate: skipping a check, raising a budget or round cap, allowing a red
  test, widening an allow-list (topic `scope`: the gates are part of the agreement).
  Agents never loosen their own gates.

Everything else follows the recommendation.

## Never a card
- Design: layout, colour, component choice, visual variants. Put them in the design
  proposal (screenshots, before/after) and let the lead look when there is time.
- Wording proposals for copy. Same place as design, unless the text has legal or money
  meaning (then `scope` or `money`).
- Technical choices inside scope. Decide, record the reason in the plan or sketch, and
  list it under "Rulings I made".
- Questions the code or history can answer. Run `understand`, cite the answer.
- A/B/B' variants built instead of asking: if a choice really belongs to the lead, ask
  one closed question with a recommendation; do not build three versions.

## Writing a good card
- `question`: one line, ends with a question mark, no jargon. In `lang`.
- `context`: 2 to 4 lines. What triggered it, what is at stake, what happens with each
  option. The lead must not need to open a file, a PR or a chat.
- `options`: 2 or 3. Each `consequence` says what changes for the user or the data,
  not for the code.
- `recommendation`: the option you would pick, with the reason in the context. It is
  pre-selected: answering "OK" means the recommendation.
- `blocks`: the batch IDs that wait. Empty for non-blocking cards.
- `default_applies_at`: ISO date or date-time. Required for reversible cards that wait
  for an answer (`blocking` with `reversible: true`, and `review_later`). Absent on
  irreversible cards: they never default.

## Example (blocking, reversible)
```json
{
  "id": "D-014", "kind": "decision", "class": "blocking", "tier": "blocking", "topic": "permissions",
  "question": "Can a team member see expense reports of other members of the same team?",
  "context": "The agreed scope says 'team members share records' but expense reports carry amounts. Batch B-07 builds the expense list. Option A keeps expense reports private; B shares them like other records.",
  "options": [
    {"key": "A", "label": "Private to the author", "consequence": "Members see only their own expense reports; managers see all."},
    {"key": "B", "label": "Shared with the team", "consequence": "Every member sees every expense amount of the team."}
  ],
  "recommendation": "A", "reversible": true,
  "default_applies_at": "2026-01-15", "blocks": ["B-07"]
}
```

## Digest format (one per day, in `lang`)
```
# Decisions <date>
## Blocking and challenges (work waits)
- D-014 Can a team member see …? → **A: private to the author** (blocks B-07; default on 2026-01-15)
## Questions (one clarify card, at most 5)
- D-021 Q1 … → **A** · Q2 … → **30 days**
## Review later: taste (work continues with the recommendation)
- …
## Rulings and defaults applied (can be reopened)
- …
## Standing approvals in force
- D-031 agents may bump patch versions of dev dependencies when the gate is green · covers: lockfile + manifest, dev only · until 2026-02-01
```

## After an answer: the approvals record
Record on the card:
- `answer`: the option key (a map per question for clarify cards);
- `answer_words`: the lead's exact words, copied, never paraphrased;
- `answered_at`: ISO date-time;
- `covers`: what the answer authorizes, as narrowly as the lead said it (batch IDs,
  scope IDs, an environment, a kind of action);
- `expires`: an ISO date, `end of <stage>`, or `until revoked`;
- `standing_rule` (optional): when the answer is a lasting permission, the rule in one
  line, e.g. "agents may bump patch versions of dev dependencies when the gate is green;
  lockfile and manifest only, no runtime dependencies".

A standing approval is cited, not remembered: an agent acting under it writes
`under D-031` in its ruling, and stays inside `covers`. Anything outside `covers`, or
after `expires`, is a fresh card. `check-cards.py --standing` lists the rules in force;
the digest repeats them. The lead revokes one by saying so: set `"revoked": true` with
the words.

## Rulings I made
Every run report ends with an exhaustive list of what the agent decided alone:
mechanical choices, taste choices applied with the recommendation, gaps ruled instead
of asked, defaults applied, standing approvals used. One line each:
```
## Rulings I made
- Kept order totals in cents · matches the existing ledger code · wrong: one migration to change
- Archived drafts after 30 days (D-021 Q2 default) · lead did not answer by the deadline · wrong: config value
- Bumped a linter dev dependency to its next patch under D-031 · gate green at abc1234 · wrong: revert one commit
```
"Exhaustive" means a reader can reopen any of them without reading the transcript.

## After an answer: next steps
If the answer changes a frozen acceptance plan, follow the unfreeze steps
in `acceptance-scenarios`. If it changes scope, update `<state_dir>/scope.md` only when
the agreement itself changed (the lead says so), never on an agent's reading.
