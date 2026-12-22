---
name: qa-triage
description: 'Use when a tester or QA agent reports results on a deployed batch. Tags each failure code, plan, data, environment or tester error before touching anything, sends only code to debug, rehearses other fixes, turns code failures into scripted tests, replays only what failed. Triggers: "QA failed", "the tester says it''s broken", "retours de recette", "le testeur a refusé le lot", "trie les échecs".'
---

# QA triage

Turns a QA verdict into closed failures: each one tagged with its real cause, routed to the
right fix, and proven before it goes back to the tester. It exists because many QA
failures come from the test plan, the test data or the environment, not the code, and
"fixing" code for those breaks correct behaviour. The QA agent's verdict is an alert, never
the only gate: scripted tests carry the regression load from then on.

## When not to use
- A defect with no tester involved: use `debug`.
- Review-bot comments on an open PR: use `babysit-pr`.
- Everything passed and the release is next: use `release-readiness`.

## Steps

1. **Bind the verdict to a SHA.** Read `.hstack/policy.md` and the batch card in
   `state_dir` (state model: `references/handoff-state.md`). Record per test
   pass / fail / impossible, the batch verdict, the round, and the SHA the tester ran on.
   Gate: PASS when the tested SHA equals the deployed SHA on the card; otherwise the
   verdict is void, BLOCKED, and you ask for a re-run on the deployed SHA.

2. **Classify every failure before touching anything.** Tags: `code`, `plan`, `data`,
   `environment`, `tester`. Use the signals in `references/triage-rubric.md`. With more than
   two failures, give each one to its own subagent with a short brief (failure text, plan
   path, fixture ID, SHA) that returns one tag, one evidence pointer, one sentence. No code
   edits in this step.
   A scripted test that fails is rerun once; a pass on that rerun is a flaky pass,
   recorded in `<state_dir>/flaky.tsv` and tagged by its cause, never closed as "passed"
   (`<plugin>/skills/verify-change/references/flaky-ledger.md`).
   Gate: PASS when every failure has exactly one tag and an evidence pointer. "Unsure"
   means reproduce it locally on the same SHA with the same fixture first.

3. **Route by tag.**
   - `code` → one fix wave: **one** fix subagent gets every `code` failure of the round
     (card path, failure IDs), never one fixer per failure. It runs `debug` per root
     cause and fixes the whole family (every site sharing it). The fix PR uses
     `templates/fix-pr-body.md` and adds a scripted E2E test that replays the tester's
     steps: red before the fix, green after. Then one `review` of the wave.
   - `plan` → correct the plan. A frozen plan changes only through a decision card
     (`review_later` unless it changes scope). Anything the tester needs goes into
     `preconditions`, never into a side note.
   - `data` → fix the fixture generator, not the fixture by hand; keep the old version so
     the bug stays reproducible. Shared environments get generated fixtures only.
   - `environment` → a dependency register row with an owner; fix through the runbook or
     the project's deploy script, then `scripts/deploy-check.sh`.
   - `tester` → reply with the exact precondition or step the tester missed. If the tester
     could not see it, that is a `plan` failure: move it into `preconditions`.
   Gate: PASS when every failure has an owner and a next action on the batch card.

4. **Rehearse non-code fixes locally.** Run the corrected test with its fixture on the
   integrated SHA. Machine-check the plan: every expected text exists in the code, every
   precondition has a fixture, every fixture loads.
   Gate: PASS when the rehearsal passes; never hand back an unrehearsed plan or fixture.

5. **Redeploy and hand back only what failed.** After fix PRs pass `review` and
   `verify-change`, deploy through the integrate-and-deploy playbook. Before asking the
   tester again, the scripted E2E suite must be green on the new SHA (one rerun per
   failed test, flaky passes recorded and named in the handoff; never rerun until
   green). Then ask for a
   re-run of the failed tests and their dependents only, round + 1, with one message in
   the format `[<task> · <state>] <one-sentence summary>` (full format in
   `references/handoff-state.md`). Name accounts by role; never put secrets or real
   customer values in a message.
   Gate: PASS when E2E is green on the new SHA and the card shows `ready_for_qa`, the new
   SHA and the new round.

6. **Escalate instead of looping.** On the 3rd failure of the same batch, set the card to
   `needs_human` and write a blocking decision card (`templates/decision-card.json`) with
   options (cut scope, change the plan, accept with a known limit) and your pick. After two
   failed fixes built on the same premise, write the premise down and test it before a
   third fix.
   Gate: BLOCKED for that batch until the human answers; other batches continue.

## Output
- Batch card in `state_dir` updated: per-failure tag, evidence, owner, round, SHA, state.
- Fix PRs (code), plan or generator changes (plan, data), register rows (environment).
- One handoff message per round to the tester; a decision card at round 3.
- Flaky passes in `<state_dir>/flaky.tsv`; the `retro` playbook fixes them at the source.
- Reply: failures by tag, what was fixed, what goes back to the tester, what waits on the
  human.

## Cost
Cheap to classify; medium per code failure (a `debug` run plus a new E2E test). Heavier
when failures are many or the tester's report lacks the SHA or the steps.
