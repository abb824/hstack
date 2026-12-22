# Verdict notes format

Write this to `<state_dir>/verdicts/<id>.notes.md`, pass it to `verdict.sh record`, and use
the same file as the PR comment body. In `code_lang`. Keep it under 30 lines; link long logs.

```markdown
## verify-change: PASS+NOTES
Head `<sha12>` · Base `<base_ref>` @ `<sha12>` · Patch-id `<id12>`
Verifier: <agent id> (not the author) · Surface: <verify skill | built-in run (weaker)>
Gate: `<gate_cmd>` exit 0 (log: <path>) · CI: green | red | none (gate run by verifier)

| Scenario | Blocking | Result | Evidence |
|---|---|---|---|
| S-01 | yes | PASS | artifacts/verify/<run>/s-01/ |
| S-02 | no | FAIL: <one line> | artifacts/verify/<run>/s-02/ |
| S-03 | yes | not run: <missing prerequisite> | (counts as failed) |
| Regression: <from How to test> | yes | PASS | … |
| Round trip: <role A → role B → role A> | yes | PASS | … |

Flaky: <test> (rerun passed; seen <n> times in flaky.tsv) | none
Notes: <observations a reviewer or the lead should know; no secrets, accounts by role only>
This verdict is void if the head SHA changes and the patch-id differs.
```

## Rules for the verdict
- PASS needs every scenario run and passed. "Looks fine", "CI green" or "the author says
  it works" are not results.
- An expected text that differs from the screen is a failure, even if the meaning is close.
  If the scenario itself looks wrong, say so in Notes and still record the failure:
  changing a frozen scenario needs a decision card, not a verifier's judgment.
- Impossible test: a scenario that conflicts with the code, the spec or another scenario
  is `FAIL: spec-conflict`, citing both sides (`S-04` expects X; `S-07` or `path:line`
  requires Y). Never an edited, skipped or weakened test.
- A test that passed only on its one rerun is a flaky pass: listed under `Flaky:`, and the
  verdict is at best PASS+NOTES (`flaky-ledger.md`).
- A fixture or account that is missing is `not run`, never PASS. Name the missing piece so
  the orchestrator can route it (plan or data, not code).
- Evidence shows the action and the resulting state, and for writes a second read-only
  view of the stored value (reopen the record, query the API), not only a success toast.
