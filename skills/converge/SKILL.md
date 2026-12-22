---
name: converge
description: 'Use after a batch or stage is called done, before handing it to QA and before release-readiness. A fresh agent compares the code at one SHA with the scope IDs and frozen scenarios and appends any missing work as new batches; it edits no spec or code and writes nothing when converged. Triggers: "is everything built", "what is missing", "converge", "qu''est-ce qui manque", "tout est livré ?", "converge le lot".'
---

# Converge

Answers one question with evidence: does the code at this SHA do everything the agreed
scope and the frozen scenarios ask for? Every gap becomes a new batch card appended to
the plan, traced to the scope ID or scenario it closes. Nothing else changes: not the
scope, not the scenarios, not the code, not existing cards. When nothing is missing,
nothing is written. It exists because agents declare victory early: a batch marked done
can skip a role, an error path or a whole item, and QA then spends a round finding what a
read of the scope would have shown.

## When not to use
- The plan itself has holes (a scope ID with no batch or no scenario) →
  `coverage-check.py` already fails; fix the plan in `plan-batches` / `acceptance-scenarios`.
- Does the change behave right on the running app → `verify-change`.
- A known failure with an unknown cause → `debug`.

## Steps
1. **Fix the target.** Name the stage or batch and the exact SHA (the integrated SHA
   that would go to QA or release). Every batch in it is at least `verified`. Run
   `python3 ${CLAUDE_PLUGIN_ROOT}/scripts/coverage-check.py <state_dir> --stage <stage>`.
   Gate: PASS when the trace is clean. FAIL → the gap is in the plan, not the code:
   back to `plan-batches` or `acceptance-scenarios`.
2. **Spawn a fresh assessor.** One subagent that wrote none of the batches and is not
   the orchestrator, read-only, on a worktree at the SHA, briefed per
   `references/assessor-brief.md`: scope items, Global Constraints, frozen scenarios,
   batch cards. Never PR bodies or worker reports: completion claims are not evidence.
   Large stages: one assessor per batch, in parallel (`fan-out`), each returning JSON.
   Gate: PASS when the assessor is not an author.
3. **Assess.** The assessor checks every scope ID, scenario, produced interface and
   constraint against the code and its tests at the SHA, and returns only gaps, typed
   `missing | partial | contradicts | unrequested`, each with source, evidence, severity,
   files and a `group`, plus the counts of what it checked.
   Gate: PASS when the counts match the inventory (scope IDs and scenarios of the target).
   Missing counts: rerun the assessor, never accept a silent report.
4. **Append.** Pipe the JSON to `python3 scripts/append-findings.py <state_dir> -`
   (this skill's folder; `--dry-run` first if you want to look). It validates every
   finding (source exists, evidence paths exist at the SHA, files named) and then:
   converged → writes nothing; otherwise one new card per group in `batches/` (status
   `planned`, `origin: converge@<sha>`, depends on the batch it completes) and one
   `## Convergence <date> @<sha>` section appended to `plan.md`. `unrequested` gaps are
   only listed: route them to `scope-and-decisions` (keep, remove, or agree).
   A `contradicts` gap where the scenario looks wrong goes to an unfreeze card, not a batch.
   Gate: PASS on `CONVERGED` or `APPENDED`; FAIL means nothing was written; fix the JSON.
5. **Close the loop.** New batches go through `plan-batches` checks
   (`check-plan.py`), then the normal build path. After they land, converge again on the
   new SHA. Gate: PASS only on `CONVERGED` before QA handoff or `release-readiness`.
   Two converge rounds on one stage that still append work → a `blocking` card
   (topic `scope`) with the remaining gaps: the scope or the cut is wrong, not the worker.

## Output
- Nothing, when converged (the reply says `CONVERGED at <sha>` with the checked counts).
- Otherwise new `<state_dir>/batches/<id>.json` cards and a `## Convergence` section
  appended to `<state_dir>/plan.md`. Existing files are never rewritten.
- In the reply (in `lang`): converged or not, the new batches with their sources, the
  unrequested items sent to `scope-and-decisions`.

## Cost
Medium: one read-only assessor per stage (or per batch, in parallel, on large stages)
plus a deterministic script. Heavier when the stage carries many scope IDs or seams.
