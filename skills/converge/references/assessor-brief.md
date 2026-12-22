# Convergence assessor: brief and findings format

## Brief (fill `templates/agent-brief.md`, pointers only)
```
Goal: say what the code at <sha> still lacks against the agreed scope and the frozen
scenarios. Read-only: you change no file anywhere.
Task: converge <stage | batch> at <sha>.
Read first: <state_dir>/scope.md (items <IDs>) · <state_dir>/plan.md (Global Constraints)
· <state_dir>/acceptance/<batch>/scenarios.md for each batch · <state_dir>/batches/<id>.json
(files, interfaces) · a worktree checked out at <sha>.
Do not read: PR bodies, worker reports, verdict notes, chat. Completion claims are not
evidence; the code at the SHA is.
Return: the findings JSON below, nothing else.
```

## How to assess
1. Build the inventory: every scope ID the stage carries, every frozen scenario, every
   interface a card says it produces, every Global Constraint.
2. Bound the search: the files the cards name, plus a keyword search for each item's
   nouns and verbs. Do not widen scope beyond what scope.md and the cards define.
3. For each item, look for the behaviour in the code (and its test), not for a file name.
   An item is met when the code does it and a test at the SHA exercises it.
4. Record only gaps, with one gap type:
   - `missing`: nothing in the code does it;
   - `partial`: it exists but misses part of the scenario or item (a role, a state, a
     value, an error path);
   - `contradicts`: the code does something the scope or a frozen scenario rules out;
   - `unrequested`: code that no scope ID or card asks for (listed, never deleted).
   If a scenario itself looks wrong, say so in `work` with gap `contradicts`: the
   orchestrator routes it to an unfreeze card instead of a batch.
5. Severity: `blocking` when the gap touches a blocking scenario, a risky area (data,
   money, permissions, auth) or makes a journey unusable; otherwise `normal`.
6. Group findings that one worker would fix together (same files, same goal) under one
   `group` label. One group becomes one batch, so keep a group to one user-facing goal.

## Findings JSON
```json
{
  "sha": "<full sha>",
  "scope": "stage S1",
  "checked": { "scope_ids": 6, "scenarios": 21, "interfaces": 9, "constraints": 3 },
  "findings": [
    {
      "id": "F1",
      "gap": "missing",
      "severity": "blocking",
      "source": "B-03/S-04",
      "scope_ids": ["P-03"],
      "from_batch": "B-03",
      "evidence": "searched src/requests/** and e2e/** for 'reject', 'rejected': no handler, no test",
      "work": "A manager can reject a pending request; the author sees \"Rejected\".",
      "goal": "A manager rejects a pending request.",
      "group": "reject request",
      "files": { "create": ["src/requests/reject.ts"], "modify": ["src/requests/routes.ts"],
                 "test": ["e2e/reject.spec.ts"] }
    }
  ]
}
```
- `source`: a scope ID (`P-03`), a frozen scenario (`<batch>/S-nn`), or a batch ID for a
  produced interface.
- `evidence`: `path:line` at the SHA for partial, contradicts and unrequested gaps (the
  script checks the paths exist); for `missing`, what you searched.
- `checked` counts are required: they prove the assessor looked at everything, and a
  report with zero findings is only "converged" when they are there.
- Converged = an empty `findings` list (or only `unrequested`).
