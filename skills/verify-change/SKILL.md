---
name: verify-change
description: 'Use before a batch is called done, merged or deployed: a non-author runs the gate command and the frozen acceptance scenarios on the real app at one exact SHA, and records PASS, PASS+NOTES or FAIL bound to head SHA, base SHA and patch-id. Triggers: "verify this PR", "is it really done", "vérifie la PR", "valide le lot".'
---

# Verify change

Produces one verdict: does this change do what its frozen acceptance scenarios say, on the
running app, at this exact SHA. Authors check what they meant to build, CI checks only what
someone scripted, and green results on one tree are easily used to ship another. So the
verdict comes from a non-author, it names the head SHA, base SHA and patch-id, and it is
void as soon as the patch changes.

## When not to use
- No frozen acceptance scenarios yet: `acceptance-scenarios` first.
- You wrote or fixed this code: you cannot verify it. Ask the orchestrator for a verifier.
- Reading the diff for defects is `review`; checking an environment after a deploy is `deploy-check`.

## Steps
1. **Pin the target.** The orchestrator spawns one verifier subagent per PR with
   `templates/agent-brief.md`: PR or branch, head SHA, base ref, scenarios path, policy
   path. The brief carries no author summary. The verifier runs
   `scripts/verdict.sh pin <base_ref> <head_sha>`.
   Gate: verifier ID differs from the author ID on the batch card; the scenarios folder
   holds `FROZEN`; for a PR, the head equals `gh pr view <n> --json headRefOid`.
   Otherwise BLOCKED.
2. **Check out exactly that SHA** in your own worktree:
   `git worktree add --detach <scratch>/verify-<sha12> <head_sha>`.
   Gate: `git rev-parse HEAD` equals the head SHA and `git status --porcelain` is empty.
3. **Run the gates.** Run `gate_cmd` from `.hstack/policy.md` there and keep the log.
   Read CI as a second signal (`gh pr checks <n>`): a red check is a FAIL, a green one
   proves nothing on its own. Where the repo has no CI, this run is the CI record: write
   `ci: none (gate run by verifier)`. A failure that also fails on the base is still a
   FAIL, reported as "base red" (base must be green: it becomes batch 0). A failed test
   is rerun **once**; a pass on that rerun is a flaky pass, recorded with
   `scripts/verdict.sh flaky "<test>" <head_sha>` and never counted as clean
   (`references/flaky-ledger.md`). Never rerun until green.
   Gate: `gate_cmd` exits 0 (flaky passes noted), else FAIL and go to step 5.
4. **Run the scenarios on the real surface.** Launch and doctor through the project's
   `.claude/skills/verify/` (none: run `verify-app` first, or fall back to the built-in
   `run` and say so in the verdict). Doctor must report the running build = head SHA.
   Play each scenario exactly as written: preconditions, account by role, steps, expected
   text. Also play the PR's "How to test" regressions, the `maybe-false` rows of the
   review file (`<state_dir>/reviews/`) as checks, and when the batch touches a
   policy `seam` or a `risky` area, the cross-role round trips of the feature map that
   cross it. Keep evidence per scenario. A scenario you cannot run (missing fixture,
   unreachable state) is recorded `not run: <prerequisite>` and counts as failed.
   **Impossible test:** when a scenario and the code (or another scenario, or the spec)
   cannot both hold, record FAIL with reason `spec-conflict` and both sides cited. Never
   edit, skip or weaken the scenario or a test to resolve it: the orchestrator routes it
   to a decision card.
   Gate: every scenario has a result and an evidence path.
5. **Write the verdict.** PASS: gates green, every scenario passed, no flaky pass.
   PASS+NOTES: gates green, every blocking scenario passed, non-blocking failures,
   flaky passes or observations listed. FAIL: anything else. Run
   `scripts/verdict.sh record <id> <verdict> <base_ref> <head_sha> <verifier> <notes.md>`
   with the notes written in the shape of `references/verdict-format.md`. Post the same
   text on the PR with `gh pr comment <n> --body-file <notes.md>` when `outward_actions`
   allows `pr-comment`; otherwise the state file is the record.
   Gate: `<state_dir>/verdicts/<id>.json` exists with all fields.
6. **Clean up.** Run the verify skill's cleanup and `git worktree remove` your worktree.
   Gate: evidence still at its named path.
7. **Keep it honest.** Before anyone relies on the verdict (ready, land, deploy), run
   `scripts/verdict.sh check <id> <base_ref> <head_ref>`. Exit 0: valid. Exit 2 (same
   patch on a new head after a rebase): re-run `gate_cmd` at the new head, and re-run the
   scenarios if the script lists files the base changed. Exit 1: void, back to step 1.
   Gate: exit 0, or the re-run passes and a new verdict is recorded.

## Integration mode
Same steps on the SHA that will deploy (all PRs of one stage, in deploy order). `<id>` is
the stage name; `base_ref` is the SHA now running on the target environment (from
`<state_dir>/deploys/<env>.json`), or the stage's starting point. Run the full suite,
every scenario of the stage, and every cross-role round trip in the feature map. The deploy
may use only this SHA.

## Output
- `<state_dir>/verdicts/<id>.json` (written by `verdict.sh`) and the notes file beside it.
- Flaky passes appended to `<state_dir>/flaky.tsv` (test, sha, date).
- Evidence under the path the verify skill names.
- A PR comment, or nothing outward when policy does not allow it.
- One line back to the orchestrator:
  `[<id> · PASS|PASS+NOTES|FAIL] head <sha12> base <sha12> patch <id12>: <reason>`;
  a FAIL reason starts with `gate`, `scenario`, `not-run`, `base-red` or `spec-conflict`.

## Cost
Medium: one verifier and one app launch per PR. Heavier with many scenarios, cross-role
journeys, a slow launch, or integration mode. Run verifiers in parallel only when the
verify skill says two instances can run side by side.
