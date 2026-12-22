---
name: acceptance-scenarios
description: 'Use before coding a batch and before handing it to QA. A non-coding agent writes When/then scenarios with fixtures and preconditions; the lead approves a plain card; the plan is frozen, then machine-checked against the integrated code. Triggers: "acceptance criteria", "test plan", "freeze the plan", "critères d''acceptation", "plan de test", "gèle le plan".'
---

# Acceptance scenarios

Produces, per batch, a frozen set of When/then scenarios, a QA plan a tester can run
without guessing, a 5 to 8 sentence card the lead approves, and later a `.verif.md`
that proves each scenario is covered by a test at an exact SHA. It exists because plans
written by the coder after the code test what was built, not what was asked, and QA
failures often come from the plan or the test data, not the code.

## When not to use
- Scope not agreed yet → `scope-and-decisions` first.
- A bug fix: the failing reproducing test is the scenario → `debug`.
- Choosing the shape of the code → `architect`.

## Steps
1. **Pick the author.** Spawn one subagent that will not code this batch, with a brief
   from `templates/agent-brief.md` pointing to: the scope items (IDs), answered decision
   cards, the batch's dependency-register rows, the spec, the fixture catalog. Never
   point it to the planned implementation. The batch's worker never writes or edits
   scenarios. Gate: PASS when the author is not the batch's worker.
2. **Write the scenarios** in `<state_dir>/acceptance/<batch>/scenarios.md` from
   `templates/acceptance-scenarios.md`, following `references/writing-scenarios.md`:
   one observable behaviour per scenario, `When <role> <does X> on <record in state Y>,
   then <observable result>`, exact user-visible text in double quotes, expected values
   derived from scope and decisions (never from code), an out-of-scope list. Add
   scenarios for each seam the batch touches (what a role must not see, old records,
   status lifecycle, computed values reaching reports). Regression scenarios are always
   blocking. Gate: PASS when every scenario has its own `Scope:` line and a Preconditions line, and
   every scope ID of the batch is cited by at least one scenario.
3. **Name the fixtures.** Every record, file or account a scenario needs is named by ID
   from the project's fixture generator or catalog. Shared environments get generated
   fixtures only, never real user data. A missing fixture becomes a generator task, or a
   dependency-register row when someone outside the repo must provide it. Dry-run the
   pack: load each fixture and check its values agree with its own expected values.
   Gate: PASS when every fixture ID exists and was dry-run. BLOCKED on a fixture with no
   owner (card written).
4. **Write the QA plan** `<state_dir>/acceptance/<batch>/qa-plan.json` from
   `templates/qa-plan.json`: one test per scenario, steps, `expected`, `blocking`.
   Everything the tester needs goes in `preconditions` (accounts by role, fixture IDs,
   record states, environment). There is no note field: a tester reads preconditions,
   not side notes. Gate: PASS when every test has steps, expected and its preconditions.
5. **Card for the lead.** Fill the card section of `scenarios.md`: 5 to 8 plain
   sentences in `lang`: what will be checked, with which accounts and data, what is not
   in this batch, what stays a risk. Send it with the daily digest as a `review_later`
   item unless the batch is at risk (then `blocking`, topic `scope`).
   Gate: PASS on the lead's approval, recorded with date and words. Until then the
   batch's worker does not start: BLOCKED.
6. **Freeze.** Record the approval with `python3
   ${CLAUDE_PLUGIN_ROOT}/scripts/coverage-check.py --freeze <state_dir>/acceptance/<batch>
   --by "<who + their words>" --card <D-nnn>`. It writes `FROZEN` with the date, the
   approver, the commit SHA when the folder is committed, and a sha256 digest of the
   files. `hooks/frozen-plan-guard.sh` (PreToolUse) then refuses edits in that folder. To
   change a frozen plan: a `scope` card, approved; the orchestrator deletes `FROZEN`,
   edits, and re-freezes with the new card ID. Gate: PASS when `FROZEN` exists and an
   edit attempt on `scenarios.md` is refused by the hook.
7. **Coverage gate (plan → build).** Run
   `python3 ${CLAUDE_PLUGIN_ROOT}/scripts/coverage-check.py <state_dir> --stage <stage>`.
   It fails when a scope ID has no scenario, a scenario has no batch, a batch has no
   scope ID, or a frozen folder changed after its freeze. Gate: PASS before the stage's first worker starts;
   FAIL → fix the trace (missing scenario: back to step 2; drift: unfreeze by card).
8. **Verify the plan before QA** (once the batch is integrated, before any QA handoff).
   A non-author agent writes `<state_dir>/acceptance/<batch>.verif.md` (outside the
   frozen folder) mapping each scenario to the test that covers it, then runs
   `python3 scripts/verify-plan.py <state_dir>/acceptance/<batch>/qa-plan.json
   --sha <integrated sha> --fixtures <catalog> --verif <batch>.verif.md`.
   It checks: each quoted expected text exists in the code at that SHA, each fixture ID
   exists, each scenario maps to a test file present at that SHA. Details:
   `references/plan-verifier.md`.
   Run `converge` on the same SHA first, so work no batch built is found before QA.
   Gate: PASS → hand to QA naming the SHA. FAIL → tag each hit: plan wrong (card to
   unfreeze), code missing (back to the worker), fixture missing (generator task).

## Output
- `<state_dir>/acceptance/<batch>/scenarios.md`, `qa-plan.json`, `FROZEN` (date,
  approver, card, freeze SHA, sha256).
- `<state_dir>/acceptance/<batch>.verif.md`: SHA, scenario → test map, verifier result.
  The frozen `qa-plan.json` keeps its `sha` placeholder; the verified SHA lives here.
- The lead's card (in `lang`), sent through the decision digest.

## Cost
Medium: one author subagent and one verifier run per batch. Heavier when the batch
touches many seams or fixtures must be generated first.
