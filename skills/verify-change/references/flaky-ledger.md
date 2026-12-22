# Flaky ledger

Shared by `verify-change` and `qa-triage`. A flaky test is a real defect (in the test, the
fixture, the environment or the code); hiding it behind reruns breaks "base must be
green" while looking like it keeps it.

## Rule
1. A scripted test (gate suite, E2E, a scenario's automated check) fails: rerun **that
   test once**, same SHA, same fixture, same environment. Never the whole suite in a loop,
   never a second rerun.
2. **Fails again**: it is red. Normal FAIL path.
3. **Passes on the rerun**: it is a flaky pass. Record it:
   `<plugin>/skills/verify-change/scripts/verdict.sh flaky "<test id>" <head_sha>`
   (appends `test, sha, date` to `<state_dir>/flaky.tsv`).
4. A flaky pass is not a clean pass. The best verdict that run can get is `PASS+NOTES`,
   with the test named under `Flaky:` in the notes and its count from the ledger.
5. Never mark a test skipped, raise its timeout, or add a retry to make it pass inside a
   verify or triage run; that is a fix, and fixes go through a batch and `review`.

## Fixing at the source
- The `retro` playbook reads `flaky.tsv`: each test with a row becomes a small fix
  batch (wait for the condition instead of sleeping, isolate shared data, pin the clock,
  remove order dependence), owned like any other batch.
- A test seen flaky on 3 different SHAs is ranked first in the next retro.
- When the fix lands, the test's rows stay (history); the retro notes the fixing SHA.

## Not a flake
- A manual or QA-agent step that failed once and passed on replay: classify it with the
  triage rubric (often `environment`, `data` or `tester`); it is not a ledger row.
- A test that fails on the base too: "base red", batch 0.
