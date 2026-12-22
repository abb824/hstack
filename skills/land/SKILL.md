---
name: land
description: 'Use when verified PRs should merge: check merge authority in the policy, merge bottom-up only the contiguous verified run with a head guard, read each merge back, re-check verdicts after any rebase, one stage at a time. Triggers: "merge the verified PRs", "land the stack", "merge les PR validées", "fusionne la pile".'
---

# Land

Turns verified PRs into merge commits on their destination, one at a time, from the bottom
of the chain, only where every PR below is verified too. A merge lands whatever its branch
holds at that second, so each merge carries a server-enforced head guard and is read back
before the next one starts. Who merges comes from the policy, never from the agent's
judgment: by default the agent prepares and the human merges.

## When not to use
- A PR has no valid verdict at its current head: `verify-change` first.
- A PR is not mergeable (conflicts, red checks, open threads): `babysit-pr`.
- Promoting to staging or production: the human does it; prepare with `release-readiness`.

## Authority
Read `authority.<env>` in `.hstack/policy.md` for the environment the destination branch
feeds (`base_branch` feeds dev unless the policy says otherwise; if unclear, use the
strictest). Default `human`. Staging and production are always `human`.

| `authority.<env>` | Agent | Human |
|---|---|---|
| `human` (default) | everything up to merge-ready, then one decision card: the run, each verdict, the exact `gh pr merge` commands | runs the merges |
| `agent-behind-gates` | merges, only while every gate below holds | reads the report |

## Steps
1. **Map the run.** List the chain bottom-to-top:
   `gh pr view <n> --json number,headRefName,headRefOid,baseRefName,isDraft,mergeable,statusCheckRollup,autoMergeRequest`.
   For each PR: `../verify-change/scripts/verdict.sh check <n> origin/<base> <head>`.
   The run starts at the lowest unmerged PR and stops before the first one without a
   valid PASS or PASS+NOTES; its top is the ceiling. Unrelated PRs stay untouched. Only
   PRs of the current stage.
   Gate: run non-empty; for a stage of several PRs, the stage review passed
   (`../review/references/stage-review.md`); the previous stage has a `deploy-check` PASS
   (plus its QA verdict when the project has external QA). Else BLOCKED: one stage at a time.
2. **Decide who merges.** Apply the authority table. For `human`, write the merge-ready
   card to `decisions` and stop.
   Gate: `agent-behind-gates` for this destination and no open blocking card on the stage.
3. **Pre-merge the lowest PR.** Checks green (`gh pr checks <n>`); mark it ready
   (`gh pr ready <n>`) now that it is verified; no auto-merge armed (if
   `autoMergeRequest` is set, `gh pr merge <n> --disable-auto` and read it back); base is
   the intended destination; head equals the verified SHA.
   Gate: all true, else stop and reconcile.
4. **Merge with a head guard.**
   `gh pr merge <n> --squash --match-head-commit <verified_sha>` (or the method the repo
   requires). Never `--admin`, never `--auto`, never bypass a merge queue, never change
   branch protection or disable a check to get through.
   Gate: exit 0.
5. **Read it back.** `gh pr view <n> --json state,mergedAt,mergeCommit,baseRefName` must
   show `MERGED`, the intended base and a merge commit; then `git fetch origin <dest>` and
   `git merge-base --is-ancestor <merge_commit> origin/<dest>`. A queued or armed merge is
   not a merge.
   Gate: all true, else stop the chain and report what you saw.
6. **Move the next PR up** (stacks only; the orchestrator does this, nobody else).
   Retarget (`gh pr edit <child> --base <dest>`), replay only the child's own commits from
   its recorded old parent tip, push with the lease rule of `babysit-pr`
   (`references/merge-safety.md`). Then `verdict.sh check`: exit 2, re-run `gate_cmd`
   (and the listed scenarios) at the new head and, if green, `verdict.sh record` the new
   head; exit 1, back to `verify-change` and the child waits.
   Gate: the child's verdict is valid at its new head; then step 3 for it. Stop at the
   ceiling.
7. **Hand to deploy.** Once the run has landed, run `verify-change` in integration mode on
   the destination SHA that will deploy, then `deploy-check`.
   Gate: PASS on that exact SHA.

## Output
- Merge commits on the destination, or a merge-ready card when the human merges.
- `<state_dir>/landings/<stage>.md`: run, ceiling, each PR with verdict, verifier, verified
  SHA, merge commit and read-back result; what waits above the ceiling and why.
- One line to the orchestrator: `[<stage> · landed k/n] ceiling PR <n> @<sha12>`.

## Cost
Cheap per PR. Heavier on stacks (every child is replayed and re-gated) and when a patch-id
changes (a new verification). Never cheaper by skipping the read-back.
