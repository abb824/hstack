---
name: open-pr
description: 'Use when a batch is done and its gates are green, to publish it as a pull request: small ordered `type(scope): subject` commits, a body with Why, What changed, Scope, How to test and Gates on the head SHA, draft until verified per policy. Triggers: "open the PR", "write the PR description", "ouvre la PR", "rédige la description de la PR".'
---

# Open PR

Produces a pull request a reviewer understands in one minute and a tester can run without
asking anything. Testers, human or agent, run exactly what "How to test" says; without it
they improvise. Commit history is part of the review, so it is small and in dependency
order. The PR stays a draft until a non-author verifies it, unless the policy says otherwise.

## When not to use
- Keeping an open PR mergeable: `babysit-pr`. Merging: `land`.
- Gates are red: fix them first (the green-gate Stop hook refuses "done" anyway).
- The branch is shared with another agent: do not rewrite its history; ask the orchestrator.

## Steps
1. **Check the tree.** In your own worktree, on your batch branch. Stop any agent you
   launched that still writes in this worktree, then read `git status`.
   Gate: only the brief's owned files changed; the branch contains today's `base_branch`
   (`git merge-base --is-ancestor origin/<base_branch> HEAD`, else rebase your unpublished
   branch); `gate_cmd` is green at HEAD.
2. **Shape the commits.** Small commits that each build, in dependency order: schema or
   storage, core logic, wiring, UI, tests. For a bug, the failing test comes before the
   fix. Messages `type(scope): subject` in `code_lang`, naming the real symbol the change
   is about. Unrelated changes leave for another batch. Before rewriting your own unpushed
   history, save `git rev-parse HEAD^{tree}`; compare it after.
   Gate: the tree is identical after any rewrite; every subject matches
   `^(feat|fix|refactor|perf|test|docs|build|ci|chore)(\([^)]+\))?: .+`.
3. **Write the body** to a scratch file, from `templates/pr-body.md` (fix PRs:
   `templates/fix-pr-body.md`), in `code_lang`, at most 40 lines. Sections in this order:
   - `## Why`: the problem in two lines, the scope IDs.
   - `## What changed`: behavior, not a file list.
   - `## Scope`: scope IDs · seams touched (from policy `seams`) or none · risk `low` or
     `at-risk` (any policy `risky` area or seam).
   - `## How to test`: env, test account by role (never credentials), entry page or
     command, numbered steps, expected result with exact text, regressions to check.
   - `## Gates`: `gate_cmd` result on `<head sha>`.
   - then each `pr_extra_sections` from policy.
   Logs, screenshots and long tables go in a PR comment, linked from the body.
   Gate: every section present and non-empty; How to test names a role and an expected
   result; `scripts/leak-scan.sh <body-file>` is clean.
4. **Push and open.** `git push -u origin <branch>` (a normal push, never a force push
   here). Then `gh pr create --base <base> --title "<type(scope): subject>" --body-file <file>`
   with `--draft` when `pr_draft_until_verified` is true (the default). A stacked
   follow-up uses its parent branch as base.
   Gate: both commands exit 0.
5. **Read it back.** `gh pr view --json number,url,isDraft,baseRefName,headRefOid,body`.
   Gate: head equals local HEAD, base is the intended one, draft state follows the policy,
   all sections are in the body. PASS, else fix with `gh pr edit` and read again.
6. **Hand off.** Return the URL and head SHA to the orchestrator, which runs `review` and
   `verify-change`. Opening a PR does not start a babysit. Mark it ready with
   `gh pr ready <n>` only once `verify-change` passed on the current head
   (`../verify-change/scripts/verdict.sh check <n> origin/<base> HEAD` exits 0).
   Gate: orchestrator has the URL and SHA.

## Output
- The PR (draft or ready per policy), with its URL and head SHA returned in one line:
  `[<batch> · PR open] <url> head <sha12> draft=<true|false>`.
- No file written in the repo beyond the commits.

## Cost
Cheap. Heavier when history needs reshaping (tree-identity check), or when the diff is so
large the body cannot explain it in 40 lines: then recommend splitting the batch instead.
