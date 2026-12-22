# Failing check first

Read at debug step 4.

## When to write a new test
Write one when the bug has an obvious, cheap, local test path: the unit, component or
integration test style the codebase already uses for that code. Skip it when the test
would need broad harness setup, brittle mocks, slow end-to-end infrastructure,
production-only state, vague repro steps, or large unrelated fixture churn.

Prefer no new test over a bad test. A bad test mostly tests mocks, encodes the current
implementation, depends on timing or global state, needs expensive infrastructure for a
small fix, or would be deleted right after it proves the fix.

## How
1. State the intended behavior, the current behavior, and the smallest observable repro.
2. Pick the narrowest existing check for that code path.
3. Write the smallest test that would have caught the bug. Derive the expected value
   from the requirement or the acceptance scenario, not from the code.
4. Run it before the fix. Quote the failure content, not only the assertion line. An
   exception, an empty result and the predicted mismatch all print red; only the
   predicted mismatch proves the test measures the bug. If it passes, or fails for
   another reason, fix the test or the repro before touching production code.
5. Fix. Rerun. Commit the test before the fix so history shows red then green.

## Data layer
Test queries against a real database engine (container or embedded), or a fake that
really evaluates filters. A hand-written fake that ignores the filter lets a wrong
predicate pass.

## When a test is impractical
Use the closest executable check: a targeted script that imports the real code (never a
copy of it), a scripted browser journey, a snapshot comparison, a log assertion, or a
focused integration call. Record it and say why a test was not written.

## Guardrails
- Never change a test to match a wrong implementation.
- Never weaken an assertion unless the expected behavior really changed, and say why.
- Flaky bug: make the test deterministic (fixed clock, seed, timezone) and say which
  signal it locks down.
- A failure found by an external tester becomes a replayable automated test in the fix PR.
