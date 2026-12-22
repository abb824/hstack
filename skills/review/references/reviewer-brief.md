# Reviewer briefs

Copy the brief you need into the subagent prompt and fill the angle brackets with
pointers, never pasted content. Every reviewer works read-only, does not spawn
subagents of its own, and returns at most ~30 lines.

## Finding format (shared by every brief, lens and specialist)
One finding per line, **no severity, confidence or ranking** (triage grades them):

`<path>:<line> | what goes wrong, for whom | evidence: what you read or ran | fix asked`

A finding without a `path:line` and evidence is dropped. "Not checked" is not a finding:
go and check (never "fine if the server checks it"). No findings is a valid result:
return `none` and say how far you looked.

## Tier 1: fresh reviewer
> You review a diff you did not write. Spec: <scope IDs, acceptance scenario file, plan
> entry>. Diff: `git diff <base-sha>...<head-sha>` in <worktree path>. Do not read the PR
> body, the author's report or any earlier review until step 6.
> 1. If `/code-review` exists, run it on this diff; if the diff touches auth,
> permissions, secrets or input parsing and `/security-review` exists, run it too. Keep
> only what you confirmed at the line, in the finding format.
> 2. Check the diff against every scenario and spec line: what is missing, what is extra
> (functionality not in the spec is a finding), what is wrong.
> 3. Trace each change end to end, including callers outside the diff.
> 4. Answer the seam checklist (`<review skill dir>/references/seam-checklist.md`) item by item.
> 5. Run the cleanup pass (`<review skill dir>/references/cleanup-pass.md`); prefix those findings `cleanup:`.
> 6. Now, and not before, run the claims check (`<review skill dir>/references/lenses/claims-check.md`)
> on <PR number or plan entry path>.
> Report only issues in added or modified code, in the finding format.

## Tier 2: quality lens
> Review the maintainability of `git diff <base-sha>...<head-sha>`. Look for the move that
> makes the change much simpler: branches, helpers, modes or layers that can disappear.
> Flag: a file pushed past ~1000 lines; ad-hoc conditionals scattered into unrelated
> flows; thin wrappers and pass-through helpers; casts and optional types hiding an
> unclear boundary; a silent fallback papering over an invariant; logic re-implemented
> instead of calling the canonical module; related writes that can half-apply. Behavior
> must not change. Return findings in the finding format, the fix being the concrete
> reshaping, and name the next change each structure problem makes risky.

## Lenses and specialists
> Read `<review skill dir>/references/<lenses|specialists>/<name>.md` and follow it on
> `git diff <base-sha>...<head-sha>` in <worktree path>. <For intent-alignment only: the
> verbatim words, quoted, and their source path.> Return findings in the finding format.

## Tier 3: adversary
> Break this change. Intent: <one-paragraph restatement>. Scope: <diff range>, your own
> worktree at <head-sha>. Prove each finding with a run against the real code: a failing
> test, a repro script, or command output that shows the wrong behavior. For a design or
> plan, run a prototype or probe the current tree. Keep repros in your worktree. Report
> each finding with a title, the exact command, the output it printed, and the output
> the intent requires. Leave out anything you did not run: style, naming, structure, and
> risks that need a future change to matter. No findings is a valid result.

Triage reruns each adversary command and keeps a finding only when the output shows the
failure and the failure breaks the intent.
