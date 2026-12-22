# Plan verifier and the `.verif.md`

Run before every QA handoff, on the integrated SHA that will be deployed, by an agent
that did not write the batch. A plan that asserts text the product no longer shows, or
points at a fixture that does not hold the case, wastes a whole QA round.

## The `.verif.md`
Lives at `<state_dir>/acceptance/<batch>.verif.md`, outside the frozen folder, because
it changes with each SHA.

```
# Verification of <batch> plan
SHA: <integrated sha>
Verifier: <agent or person, not the batch's author>
Result: PASS | FAIL

| Scenario | Covered by | Kind |
|---|---|---|
| S-01 | e2e/requests.spec.ts::manager approves a request | e2e |
| S-02 | src/requests/status.test.ts::cannot approve twice | unit |
| S-03 | manual: needs a real third-party sandbox (row R-04 in the register) | manual |
```

- Every scenario of the frozen plan has one row.
- `Covered by` is `path::test name`. The path must exist at the SHA.
- `manual` is allowed only with a reason and, when it depends on something outside the
  repo, the dependency-register row. Blocking scenarios should not stay manual for more
  than one batch: plan the automated test.

## The script
```
python3 scripts/verify-plan.py <qa-plan.json> --sha <sha> \
  [--fixtures <expected_values.json | fixture dir>] [--verif <batch>.verif.md] \
  [--fixture-pattern 'FX-[A-Za-z0-9_-]+'] [--repo <path>]
```
Checks, each reported as FAIL with the test ID:
1. Every test has non-empty `steps` and `expected`; the plan has `preconditions`; no
   free-text note field (`note`, `notes`, `comment`, `remarks`) anywhere.
2. Every text in double quotes (or « ») inside `expected` exists in the repo at the SHA
   (`git grep -F`). That covers translation catalogs kept in the repo.
3. Every fixture ID (listed in `fixtures`, or matching the pattern anywhere in the plan)
   exists in the fixture source: a key of the JSON file, or a file or folder whose name
   starts with the ID.
4. Fixture IDs mentioned in steps or preconditions are also listed in `fixtures`.
5. With `--verif`: every test ID has a row, and every `path::name` path exists at the SHA.

Exit 0 and `verify-plan: PASS` when clean, exit 1 with the list otherwise.

## What a FAIL means
- Quoted text missing → either the plan is wrong (the product deliberately changed:
  card to unfreeze) or the code is missing it (back to the worker). Decide which from
  the scope and decisions, not from the code.
- Fixture missing → generator task; never let the tester pick a look-alike.
- No covering test → the batch is not done; the worker adds the test.
