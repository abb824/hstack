# Stage review (stacked rebuild)

Read before a stage of several PRs deploys to a shared environment. Reviewing each PR
against its own spec misses what only shows when they are combined: conflicts spread over
many files, a silent merge that drops a guard, two PRs that each re-implement one rule.

## Procedure
1. Branch `stage/<name>` from the current `base_branch` at an exact SHA. The base must be
   green (`gate_cmd` and the full suite). If it is red, stop: fix it first as batch 0.
2. List the waiting PRs in deploy order: foundations first (roles, permissions, data
   model, migrations), then the journeys that use them. Use the plan's `depends_on`.
3. Apply them one at a time (merge or cherry-pick, never squash several together).
   After each one:
   - run the full suite and the typecheck, not only the PR's own tests;
   - record a per-PR line: PR, SHA after apply, suite result, conflicts and how they
     were resolved;
   - reuse earlier conflict resolutions (`git rerere` on) so the real merge later
     matches what was tested.
4. On the stacked result, run the seam checklist and one fresh tier 1 reviewer on the
   combined diff, looking only for cross-PR issues.
5. Cross-PR findings go through the same triage (`triage.md`). Then **one** fix subagent
   gets the review file and every open row, never one fixer per finding, followed by one
   scoped re-review of the fix range. What is still open after that is ruled on as in
   `triage.md` (park with a ruling, or a decision card if load-bearing).
6. Open one integration PR for the stage, or hand the ordered list to `land`.
7. After the stage ships, later batches rebase on the new `base_branch`.

## Gate
PASS when every PR has a green full-suite line on the stacked SHA and no blocking
cross-PR finding is open. A PR that turns the suite red is removed from the stack and
sent back, with the failing command; the rest of the stack is rebuilt without it.

## Output
`<state_dir>/reviews/stage-<name>-<sha>.md`: the ordered table, conflict notes, the
seam checklist, raw findings, the triage log and rulings.
