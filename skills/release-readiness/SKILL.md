---
name: release-readiness
description: 'Use before promoting a tested build to staging or production. Closes the dependency register, writes the runbook, diffs env-var names across environments, writes release notes for the human and a 30-minute demo script, then hands the go to the human. Triggers: "prepare the release", "ready for staging?", "prépare la mise en préprod", "on peut livrer ?", "prépare la release".'
---

# Release readiness

Produces a release pack for one release SHA: closed dependency register, runbook, env
name diff, release notes in the policy `lang`, a demo script of 5 to 8 key journeys, and
one decision card asking the human to promote. Staging and production deploys are done by
the human; this skill makes that click safe and boring. It exists because releases fail on
what lives outside the repo (a variable missing in one environment, a job scheduled
nowhere, an upstream service on an old version), not on the code that QA already passed.

## When not to use
- Deploying verified PRs to the dev environment: use `land` then `deploy-check`.
- QA failures still open on the release: finish `qa-triage` first.
- The human only wants to know where things stand: use `catch-up`.

## Steps

1. **Pin the release unit.** Read `.hstack/policy.md`. Name the release SHA, the target
   environment, and the batches and scope IDs it contains (from the batch cards in
   `state_dir`). Check that this exact SHA has a green QA status and a green scripted E2E
   run (commit status, or the verdict file whose `sha` equals it). A verdict on another
   SHA does not count, and the QA agent's verdict alone does not count.
   Gate: PASS when both are green on the release SHA; otherwise BLOCKED, and nothing below
   is promoted.

2. **Close the dependency register** (`templates/dependency-register.md`). Every row must be
   `closed` and verified in the target environment. A row with no owner becomes a decision
   card now. Never cover a missing input with a fallback status.
   Gate: PASS when no row is open; an open row is BLOCKED with its owner named.

3. **Diff environment variable names, never values.** Get name-only dumps for each
   environment (`cut -d= -f1`, never `cat`), then run
   `scripts/env-diff.sh names.dev names.staging names.prod`. List the scheduled jobs per
   environment and check each job's own environment has every variable its command
   reads, and that every job the release needs is scheduled where it must run.
   See `references/release-pack.md` for the commands.
   Gate: PASS when env-diff exits 0 and every job check passes, or each gap has a register
   row and a runbook step. Any value printed into a file or chat is FAIL: delete it.

4. **Write the runbook** from `templates/runbook.md` into
   `<state_dir>/releases/<release>/runbook.md`: backup and restore check, migrations in
   order, one-shot scripts (dry-run then apply), job entries, upstream versions, deploy,
   `scripts/deploy-check.sh`, rollback. Then give it to a fresh subagent that did not
   write it, with only the file path: "list every step you could not execute from this
   text alone".
   Gate: PASS when that list is empty.

5. **Write the release notes** in `lang`, for the people who will use the product: one line
   per scope ID on what changes for them, known limits, what is not in this release. No
   SHAs, file paths or tool names.
   Gate: PASS when every line traces to a merged PR or a scope ID, and every scope ID in
   the release has a line.

6. **Write the demo script** (`references/release-pack.md` has the shape): 5 to 8 key
   journeys that fit 30 minutes on the dev environment, each with account by role (never
   credentials), fixture IDs, steps, and what to look at. Prefer a short played demo over
   a long manual test guide. Have an agent play each journey once on the release SHA and
   attach the evidence (screenshot or E2E run).
   Gate: PASS when every journey was played with evidence; a failing journey goes to
   `qa-triage` and this step is BLOCKED.

7. **Hand the go to the human.** Write one decision card (`templates/decision-card.json`,
   tier `blocking`, topic `scope`, `reversible: false`) in `decisions`: "Promote `<sha>` to
   `<env>`?" with the pack's checklist as context and the recommendation pre-selected.
   Tell the human through `catch-up`. The human runs the demo and promotes. Agents never
   deploy to staging or production unless `authority.staging` says otherwise in writing;
   `authority.prod` is always human. After the human deploys, run `scripts/deploy-check.sh`
   read-only and report the result.
   Gate: PASS on an explicit go and a green deploy-check; no go means nothing moves.

## Output
- `<state_dir>/releases/<release>/`: `runbook.md`, `release-notes.md` (in `lang`),
  `demo.md`, `env-names.txt` (names only), `checklist.md` (gate of each step with
  PASS / FAIL / BLOCKED and evidence pointers).
- One decision card in `decisions`, announced through `catch-up`.
- Reply: the release SHA, each gate result, and what waits on the human.

## Cost
Medium. One fresh-reader subagent for the runbook and one agent playing the demo journeys.
Heavier with more environments, remote name dumps, or many scheduled jobs.
