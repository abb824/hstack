---
name: plan-batches
description: 'Use when agreed work spans more than one PR or about two files. Cuts it into dependency-ordered thin slices, one user-facing goal each, with exact files, interface signatures, gate command and a short brief; adds global constraints, review focus and a pre-flight conflict table; names a pilot; stops for the go. Triggers: "plan this", "split into PRs", "découpe en lots", "fais le plan".'
---

# Plan batches

Writes `<state_dir>/plan.md` and one batch card per batch. Each card is the worker's
whole brief: one user-facing goal, the exact files to create, modify and test, the
interfaces it consumes and produces with exact signatures, a pointer to its frozen
scenarios, and the gate command with the output that means PASS. Then it stops for the
lead's go. It exists because parts built as parallel silos meet for the first time in QA,
where every seam fails at once; workers guess the names their neighbours use, a journey
ships before the roles it relies on, and branches cut from a stale base silently contain
each other.

## When not to use
- One or two files, an obvious approach, one PR: skip the plan, say so, build it.
- A defect with an unknown cause → `debug`.
- The shape of a cross-module change is still open → `architect` first.

## Steps
1. **Base is green.** Run `gate_cmd` on the head of `base_branch`. Gate: PASS when green.
   If red, batch 0 makes it green (or quarantines the test with a tracked item approved
   by a card) and is first in the plan. No "known red".
2. **Inputs are ready.** Every piece has a scope ID and no open clarify gap
   (`scope-and-decisions`), the dependency register is filled (`dependency-register`),
   each boundary-crossing change has a sketch (`architect`). Delegate code reading to
   `understand` subagents and keep only their conclusions. Gate: PASS when each input
   exists or is planned as a prerequisite batch. BLOCKED only for the batches named by an
   open blocking card.
3. **Plan header.** In `plan.md` (format: `references/plan-file.md`): **Global
   Constraints**, copied verbatim from `scope.md` (limits, versions, naming, language,
   rules every batch obeys); **Review Focus**, the at most 5 inputs or failure modes the
   scope implies but no scenario tests, most likely first, each with the batch that will
   add its test. Gate: PASS when both sections exist ("none found: <why>" is allowed for
   Review Focus, an empty section is not).
4. **Cut the batches** (rules: `references/cutting.md`). One batch = one PR, one worker,
   ONE user-facing goal, a brief (card + plan section) under ~1,600 tokens. Prefer thin
   end-to-end slices over one batch per layer or per role. Foundations first: data
   model, roles and permissions, the shared base workers reuse. A story split over 3 or
   more batches starts with a **tracer** batch: the thinnest path through every layer.
   Fill each card: `goal`, `scope_ids`, `depends_on`, `owned`, `files` (create / modify /
   test), `interfaces` (consumes / produces, exact signatures, copied identically across
   cards), `scenarios` pointer, `gate` (cmd + expect), migrations, `seams`, `risk_tags`,
   `risk`, out of scope. Gate: PASS when every card is complete.
5. **Order, conflicts, pilot.** The order is computed from `depends_on`, never by hand.
   Group batches into stages that deploy together. Mark one `pilot` (often the tracer):
   it goes through the whole pipeline before any other worker starts; after it, at most
   `max_open_batches` are open per stage. Run
   `python3 scripts/check-plan.py <state_dir>/batches` (this skill's folder). It prints
   the order and the **pre-flight conflict table** (each pair sharing a file or an
   interface → sequential or parallel); paste the table into `plan.md` and rerun.
   Gate: PASS when it prints `plan: PASS`; FAIL lists cycles, missing fields, file or
   interface clashes, signature mismatches, oversize briefs, a missing tracer or pilot.
6. **Write the batch sections.** One short section per batch (builds, you will see,
   verified by), the waiting list, and what stays unproven. Before estimating any gain,
   ask for real usage numbers; without them, label the estimate an assumption.
   Gate: PASS when a fresh agent could build any batch from its card, its section, the
   Global Constraints and its scenarios alone.
7. **Stop for the go.** Send the lead a summary in `lang`: stages, pilot, at-risk
   batches, parallel pairs, batches waiting on cards or register rows. One `review_later`
   card for the go, or `blocking` when a stage carries data, money or permission changes.
   Record the go with date and the lead's words. Gate: PASS only on an explicit go.
8. **Plan → build gate.** Before the first worker of a stage starts, once its scenarios
   are frozen (`acceptance-scenarios`), run
   `python3 ${CLAUDE_PLUGIN_ROOT}/scripts/coverage-check.py <state_dir> --stage <stage>`.
   Gate: PASS when every scope ID has a batch and a scenario, every scenario a batch,
   every batch a scope ID, and no frozen folder changed after its freeze. Until then no
   worker starts: BLOCKED.

## Output
- `<state_dir>/plan.md`: header (Global Constraints, Review Focus), order, pre-flight
  conflict table, batch sections, waiting list, still unproven.
- `<state_dir>/batches/<id>.json`, one card per batch, status `planned`.
- In the reply (in `lang`): the order, the pilot, at-risk batches, what waits on whom.

## Cost
Medium: inline planning plus a few `understand` subagents for unfamiliar code. Heavier
with many stages, many shared interfaces, or when sketches must be drawn first
(`architect`).
