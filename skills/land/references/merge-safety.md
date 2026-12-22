# Merge and restack safety

Read before any merge, rebase, retarget or push that touches a PR in the run. These checks
add revision and destination guards; they never grant merge authority.

## Before touching topology
- List every PR the operation can affect (the PR and its descendants). Leave unrelated PRs
  alone.
- For each, read `autoMergeRequest` (`gh pr view <n> --json autoMergeRequest`). If one is
  armed, disable it (`gh pr merge <n> --disable-auto`) and read it back as `null` before
  rebasing, retargeting or pushing. An armed merge lands whatever head is ready.
- If anything changes while you work (a PR merges, a head moves), stop and reconcile the
  real state before going on.

## Preserve concurrent writes
Capture the remote branch SHA right before rewriting, and check exactly one ref came back:
```bash
captured=$(git ls-remote --exit-code origin "refs/heads/$branch" | cut -f1)
```
A prior read or an implicit lease is not enough: a background fetch can move a tracking ref.

## Replay a child after its parent merged
After the parent's squash merge is confirmed on the destination, the child still carries
the parent's old commits. Replay only the child's own work, from the old parent tip you
recorded when the chain was mapped (never inferred from the new squash commit):
```bash
git fetch origin "$dest"
git merge-base --is-ancestor "$old_parent_tip" "$child"        # must succeed
git log --oneline "$old_parent_tip..$child"                     # only child work?
git rebase --onto "origin/$dest" "$old_parent_tip" "$child"     # in the child's clean worktree
git push --force-with-lease="refs/heads/$child:$captured" origin "HEAD:refs/heads/$child"
```
If the range holds anything but the child's work, rebuild the boundary before going on. If
the lease refuses the push, fetch and reconcile; do not refresh the lease and retry. Then
inspect the new diff, run `verdict.sh check`, and run the checks at the new head.
Force-push follows the single rule in `babysit-pr`: only a branch one agent owns.

In zsh, write refspecs as `"${sha}:refs/heads/$b"`: `$sha:r…` reads as a history modifier.

## What the server guards, and what it does not
- `gh pr merge --match-head-commit <sha>` (REST `sha`, GraphQL `expectedHeadOid`) makes
  the server refuse the merge if the head moved. Always pass the verified SHA.
- Nothing guards the base. Read `baseRefName` right before and right after the merge; the
  two reads are not atomic, so stop if they differ.
- Queues and auto-merge may land a later revision than the one verified. hstack never arms
  them. If the repo requires a queue, stop at merge-ready and hand to the human.

## After the merge
Confirm `state: MERGED`, the intended base, a non-null merge commit, then
`git merge-base --is-ancestor <merge_commit> origin/<dest>`. If the service cannot report
one of these, the outcome is unconfirmed: report it as such.
