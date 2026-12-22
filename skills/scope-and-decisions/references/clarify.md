# Clarify: a few sharp questions, asked once, in one card

The lead answers asynchronously, so all questions of a round travel in ONE clarify card
(`"kind": "clarify"`), not one message per question. At most 5 per round. Run a second
round only if an answer opened a new high-impact gap.

## 1. Coverage scan
For the scope items the request touches, mark each row Clear / Partial / Missing.
Keep the table in your notes; show it only when no question is asked.

| Category (`category` value) | Look for |
|---|---|
| scope | outcome and success signal, roles involved, explicit out-of-scope |
| data | records, fields, identity and uniqueness, statuses and their transitions, old records |
| permissions | who sees and does what, per role; sharing; invitations |
| money | amounts, rounding, caps, who pays, what is shown vs stored |
| edge_cases | empty, duplicate, concurrent edit, partial failure, undo, limits |
| non_functional | volume, latency, availability, privacy, audit trail, language |
| outside_dependencies | inputs from people or systems outside the repo, formats, owners |

Also flag vague words ("fast", "simple", "secure") that a test cannot check.

## 2. Explore before asking
For each Partial or Missing row, check whether the repo already answers it: existing
code, tests, migrations, history, docs, earlier decision cards. Give that to one
`understand` subagent per cluster of gaps and keep only its cited conclusion. A gap the
repo answers is closed with a citation, not asked. A gap an experiment can settle gets a
prototype or a measurement, not a question.

## 3. Rank and cut
Score each remaining gap: impact (1 to 3: does the answer change the data, the tests,
the plan, or what a user sees?) × uncertainty (1 to 3: how likely is a wrong guess?).
Keep the top 5. Do not ask:
- what would not change the build or the tests;
- implementation choices (which library, which file): those are rulings;
- design or wording: those go to the design proposal;
- two low-impact questions while a high-impact category is still open.
Every gap you do not ask is ruled with the recommendation and listed in "Rulings I made".

## 4. Write each question
- `question`: a full question ending with `?`, understandable without any ID or file.
- `why`: one plain line, what goes wrong if we guess.
- `options`: 2 to 5, mutually exclusive, each with its consequence for the user or the
  data. Or, when no discrete options exist, `short_answer` (5 words at most) holding the
  suggested answer.
- `recommendation`: pre-selected; the reason goes in `why` or the option's consequence.
- `impact`, `uncertainty`, `scope_ids`.
Order questions by impact × uncertainty, highest first. The card's `tier` follows the
highest-stakes question: `blocking` only when a question is about scope, data,
permissions or money; otherwise `review_later`.

## 5. Write the answers back
When the lead answers, record `answer` as a map (`{"Q1": "A", "Q2": "B"}`) and the exact
words in `answer_words`. Then update `<state_dir>/scope.md`:
```
## Clarifications
### 2026-01-14 (D-021)
- P-03 · Can a member see the team's expense reports? → Only their own; managers see all.
```
and amend the scope item itself so it no longer contradicts the answer (replace, do not
append a second version). Lines under Clarifications start with the date or the scope
ID inside a sentence, never as a new item. A clarify answer is the lead's word, so it may
change `scope.md`; an agent's own reading never does. If an answer touches a frozen
acceptance plan, follow the unfreeze steps in `acceptance-scenarios`.

## Example
```json
{
  "id": "D-021", "kind": "clarify", "tier": "blocking", "topic": "permissions",
  "context": "Three gaps in P-03 and P-05 the code cannot answer. Work on B-04 waits for Q1 only.",
  "questions": [
    {"id": "Q1", "category": "permissions", "impact": 3, "uncertainty": 3, "scope_ids": ["P-03"],
     "question": "Can a team member see expense reports of other members?",
     "why": "Expense reports carry amounts; a wrong guess exposes money data.",
     "options": [
       {"key": "A", "label": "Own expense reports only", "consequence": "Managers see all; members see theirs."},
       {"key": "B", "label": "Whole team", "consequence": "Every member sees every amount."}],
     "recommendation": "A"},
    {"id": "Q2", "category": "edge_cases", "impact": 2, "uncertainty": 2, "scope_ids": ["P-05"],
     "question": "How many days may a draft stay unsent before it is archived?",
     "why": "Sets the cleanup job and one acceptance scenario.",
     "short_answer": "30 days", "recommendation": "30 days"}
  ],
  "reversible": true, "default_applies_at": "2026-01-15", "blocks": ["B-04"]
}
```
