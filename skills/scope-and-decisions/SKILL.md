---
name: scope-and-decisions
description: 'Use when a new request arrives, when it is ambiguous, when work may exceed the agreed scope, or when a choice needs the human. Restates the goal, ties work to scope IDs, asks at most 5 ranked clarifying questions in one card, sorts every other choice into mechanical, taste or blocking, and records approvals in the lead''s words. Triggers: "is this in scope", "clarify", "ask the lead", "nouvelle demande", "c''est dans le périmètre ?", "clarifie", "prépare les décisions".'
---

# Scope and decisions

Turns a request into work traced to the agreed scope, closes the ambiguities that would
cause rework with a few sharp questions, and turns every remaining choice into either a
logged ruling or a decision card the lead can answer in one tap. It exists because work
that runs ahead of the agreement gets reverted, vague asks get guessed instead of asked,
and many low-stakes cards cost the lead more time than the work they block. Most answers
are the recommended option, so the recommendation is pre-selected and only a few kinds
of question may stop work.

## When not to use
- How existing code works → `understand`.
- A technical choice inside agreed scope (which shape, which library) → `architect`:
  decide it, log it as a ruling, no card.
- Design or wording proposals → they live with the design proposal, never as cards.

## Steps
1. **Restate.** In 3 to 5 lines, in `lang`: the outcome for the user (not the steps),
   who it is for, the smallest change that reaches it, and what you will not do. If the
   ask is vague, sharpen it with `references/sharpen.md`; settle by prototype anything an
   experiment can settle. Gate: PASS when the restatement names an outcome and a smallest
   change. If the request contradicts itself or the agreed scope: a `challenge` card
   (step 4), BLOCKED.
2. **Map to scope.** Read the agreed scope (`<state_dir>/scope.md`, one short ID per item,
   e.g. `P-03`). Give every piece of the request the ID(s) it implements. A piece with no
   ID is outside the agreement: say so in one line, write a `scope` card "needs
   agreement", and do not build it. If the lead wants it built before agreement, it goes
   on its own branch marked "to present", never on `base_branch`.
   Gate: PASS when every piece has a scope ID or a needs-agreement card. Nothing without
   an ID reaches `plan-batches`.
3. **Clarify** (protocol in `references/clarify.md`). Scan the mapped items against the
   coverage list: scope, data, permissions, money, edge cases, non-functional, outside
   dependencies. Mark each Clear / Partial / Missing. For each gap, first try to answer it
   from the code, history or docs (an `understand` subagent; keep its conclusion): what
   the repo answers is not asked. Rank the rest by impact × uncertainty and keep at most
   5, each a choice of 2 to 5 options or a ≤5-word answer, with the recommendation
   pre-selected and one line on why it matters. All of them go in ONE clarify card.
   Gate: PASS when every Partial/Missing row is answered from the repo, asked in the card,
   or logged as a ruling. More than 5 open gaps: ask the top 5, rule the rest, list them.
4. **Sort every other choice** into one class (rules: `references/decision-cards.md`):
   - `mechanical`: one clear answer. Decide, no card; log it under "Rulings I made";
   - `taste`: close options or optional extras. Not blocking: a `review_later` card
     batched in the stage digest; work goes on with the recommendation;
   - `challenge`: the premise or the scope itself looks wrong. Blocking, never
     auto-decided, no default;
   - `blocking`: data model, statuses, money, permissions, scope, an irreversible action,
     or loosening a gate. Only the batches it names wait.
   Design, layout and wording are none of these: they go to the design proposal.
   Gate: PASS when every choice has a class.
5. **Write the cards.** One file per card, `<decisions>/D-<nnn>.json`, from
   `templates/decision-card.json`, in `lang`. Reversible cards that wait carry
   `default_applies_at` (default: one working day after the digest goes out);
   irreversible and challenge cards never get a default. Run
   `python3 scripts/check-cards.py <decisions>` (this skill's folder).
   Gate: PASS when it prints `cards: clean`; FAIL lists the cards to fix.
6. **Batch and send.** One digest per day, `<decisions>/digest-<YYYY-MM-DD>.md`: blocking
   and challenge first, then the clarify card, then taste (review later), then rulings,
   then standing approvals in force (`check-cards.py --standing`). Send only through a
   channel `outward_actions` allows; otherwise leave it in the state dir and tell the
   orchestrator. A single card goes out alone only when it stops every running batch.
   Gate: PASS when today's digest exists and no other card went out alone.
7. **Sweep and record.** On every wake, for each answer record `answer`, `answer_words`
   (the lead's exact words, copied), `answered_at`, and `covers`. An answer that grants
   a lasting permission ("agents may bump patch versions of dev dependencies when the gate is green") also gets
   `standing_rule` and `expires`: from then on agents cite it by card ID instead of
   asking again, and only within `covers`. Write clarify answers back into `scope.md`
   (`references/clarify.md`). Past `default_applies_at`, apply the recommendation, set
   `"resolved": "default"`, list it in the next digest. Gate: PASS when no reversible card
   is past its deadline unresolved and `check-cards.py` is clean. A batch is BLOCKED only
   by the blocking cards it names.

## Output
- `<state_dir>/intake.md`: the restatement and the scope map (piece → scope ID or card).
- `<state_dir>/scope.md`: a `## Clarifications` section with each answered question.
- Cards in `<decisions>/D-<nnn>.json`; one digest per day in `<decisions>/`.
- In the reply (in `lang`): the restatement, what is out of scope, the cards and which
  batches each blocks, then **Rulings I made**: an exhaustive list, one line each,
  `what · why · cost if wrong`. Every run report that used this skill ends with that list.

## Cost
Cheap: inline. Medium when gaps need code reading (one `understand` subagent per gap
cluster, conclusions only) or the scope document is long (one subagent returns only the
piece → ID table).
