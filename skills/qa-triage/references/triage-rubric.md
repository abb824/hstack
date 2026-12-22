# Triage rubric

Classify before acting. Fixing code for a plan or data failure breaks correct behaviour.

| Tag | Signals | Check that settles it |
|---|---|---|
| `code` | Same steps and fixture fail locally on the tested SHA; behaviour contradicts the frozen scenario | Local reproduction on the same SHA with the same fixture |
| `plan` | Expected text or behaviour is not what the agreed scope says; the plan asserts something the product deliberately changed; a needed value sits outside `preconditions` | Compare the plan line with the scenario file and the scope ID |
| `data` | The fixture does not contain the case under test; values inside the fixture contradict each other; the tester used a look-alike record instead of the named fixture | Load the named fixture, compare with its `expected_values` |
| `environment` | Works locally on the same SHA, fails on the shared environment; missing variable, job, upstream version, stale build | `scripts/deploy-check.sh`, env name diff, logs on the environment |
| `tester` | Steps skipped or done out of order; wrong account role; precondition present and visible but ignored | Replay the tester's own steps exactly as reported |

Rules:
- One tag per failure. If two apply, split it into two failures.
- `impossible` results (the tester could not run the test) are almost always `plan`,
  `data` or `environment`. Never `code` without a reproduction.
- A scripted test that passed only on its one rerun is not closed: it gets a ledger row
  (`flaky.tsv`) and a tag for its likely cause (timing in the code, shared or stale data,
  a slow environment). A manual step that passed on replay is not a flake: tag it.
- A failure that would be a security, permission or data-loss bug if real is treated as
  `code` until proven otherwise, and ranked first.

## Recording a recurring non-code pattern

When the same kind of non-code failure shows up twice, record it so the next triage is
faster, and hand it to `lessons-to-checks` to become a check (for example a plan linter).

```markdown
### <short pattern name>
- Confidence: candidate | recurring | strong
- Tag: plan | data | environment | tester
- Signal: <phrases or context that identify it>
- Not this pattern when: <risk boundaries>
- Source: <batch, round, failure ID>
```

`candidate` for one or two cases, `recurring` after several confirmed, `strong` only when
narrow and repeatedly verified. Security, permission and data findings never become a
skip pattern.
