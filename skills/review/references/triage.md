# Triage, fix rounds and rulings

Read by the triage subagent (step 5), the re-reviewer, and the orchestrator at the cap.
Reviewers do not grade; triage does, once every reviewer has reported, from the code.

## Triage brief
> Review file: <state_dir>/reviews/<batch>-<sha>.md. Spec: <pointers>. Worktree at
> <head-sha>. Grade every finding under `## Raw findings` and write the `## Triage log`.
> Return only the counts per grade and the IDs of `blocking` rows.

## Procedure
1. **Reuse logged rows.** For each finding, look for a row already in `## Triage log`
   (an earlier round or a resumed review). Same location, same claim, and the code there
   still reads as the row says: copy the row with `carried` in front of the evidence and
   do not verify it again. A `false` or `parked` row is not reopened by a reworded finding.
2. **Verify the claim, not the fix.** At the cited `path:line`, does the bad outcome
   happen? Follow callers and upstream guards until you can answer. A true fact about
   nearby code settles nothing. Code that fails loudly on a state nobody showed reachable
   is correct. Rerun every adversary command. Verification-gap findings arrive with
   their own evidence: open the cited test line, do not redo the search.
3. **Grade exactly once.**
   - `blocking`: breaks a frozen scenario, the spec, a data, money, permission or security
     invariant, a seam item, loses or corrupts data, or turns a gate red.
   - `fix-before-deploy`: real and contained; may merge into the integration branch, must
     be fixed before the stage deploys to a shared environment.
   - `minor`: real, low harm (naming, cleanup, small simplification). Also a real but
     rare defect whose fix adds guards, branches or parameters.
   - `false`: the outcome does not happen at that line. Write the disproof.
   - `maybe-false`: the code cannot settle it. Write the check that would (a query, a
     run, a scenario). Use only when reading truly cannot decide.
   When harm is real but its size unclear, take the higher grade. A harm you cannot name
   ("messy") is `false` or `maybe-false`, not `minor`.
4. **Merge** rows that share one root cause into the first one (`dup of T-03`); keep
   every row.

`intent:` findings that would change scope are graded but routed to a decision card,
never to a fixer. `maybe-false` rows go to `verify-change` as extra checks for this PR; in a `risky` area
they count as `blocking` until that check runs.

## Row format (`## Triage log`)
| ID | Source | path:line | Claim (one line) | Grade | Evidence, disproof or check | Round | Status |
|---|---|---|---|---|---|---|---|
| T-01 | tier1 | src/a.ts:42 | refund ignores partial rows | blocking | read a.ts:30-60, no filter on status | 0 | open |

Status: `open`, `fixed @<sha12>`, `dropped` (minor, not worth it), `parked` (see Rulings),
`card D-nnn`. Never delete a row.

## Fix rounds (cap 2)
- One fixer per round gets the review file path and the list of open row IDs, never one
  fixer per finding. It fixes, reruns the tests covering the changed code, and reports
  the command and its output.
- Round 1: resume the author worker if the harness can message it (its context is
  intact). Otherwise, and always in round 2, a fresh worker reads the review file as
  its memory: "A previous attempt left these rows open; you own them now."
- **Re-review**, scoped: a fresh reviewer gets `git diff <previous-head>...<new-head>` and
  the open rows. It marks each row `addressed` or `not addressed` and reports new
  breakage in the fix delta only, in the finding format. Triage grades the new findings;
  observations outside the delta become `minor` rows and never extend the loop.

## At the cap: rulings
The orchestrator rules on each row still open after round 2. Do not rule earlier just
to end a loop.
- **Load-bearing**: it breaks a frozen scenario or a `risky`-area invariant, or a later
  batch builds on it, or it reveals a plan defect. Write a decision card with options
  and a pick; the batch is BLOCKED; other batches continue.
- **Not load-bearing** (contestable, or real but nothing builds on it): park it. Write
  under `## Rulings`: `T-07 parked: <what> | why the code stands | cost if wrong`.
Every ruling also goes to the run report under "Rulings I made". A silent discard is
forbidden.
