---
name: deploy-check
description: 'Use right after any deploy: prove the running artifact is the verified SHA, the service was recreated, migrations ran and a smoke journey passes, then mark shipped PRs with a deploy comment naming env + SHA. Read-only on staging and production. Triggers: "check the deploy", "is dev on the right version", "vérifie le déploiement", "c''est la bonne version en dev ?".'
---

# Deploy check

Proves that what runs in an environment is the exact SHA that was verified, that it really
restarted on the new build, that its migrations ran and that a user journey works there.
A deploy can report success while it rebuilt stale code. The shipped PRs then get a deploy
comment naming the environment and SHA (e.g. `deployed: <env> <sha12>`); testers and QA
agents key off this comment. One stage per deploy, so every failure maps to one PR.

## When not to use
- Before a deploy, to decide what ships: `verify-change` (integration mode) and `land`.
- Promoting to staging or production: the human does it, prepared by `release-readiness`.
  Run this skill only afterwards, read-only.
- A defect found on the environment: `debug` on the deployed SHA.

## Steps
1. **Pin what should run.** Expected SHA = the integrated SHA with a valid verdict
   (`../verify-change/scripts/verdict.sh check <stage> <base_ref> <sha>` exits 0). Shipped
   PRs = PRs landed since the SHA recorded in `<state_dir>/deploys/<env>.json`.
   Gate: verdict valid and all shipped PRs belong to one stage, else BLOCKED.
2. **Know who deploys.** dev: the agent runs the project's own deploy script only when
   `authority.dev: agent-behind-gates` and every gate is green; new env vars, cron jobs
   or scripts with real effects need an approved decision card first. Staging and
   production: the human deploys; the agent waits for "done" and then runs steps 3 to 5
   read-only. Before an agent deploy, make sure the deploy host is at the SHA (gotcha 1),
   and note the deploy start time.
   Gate: authority allows this deploy, or the human reported it done.
3. **Prove the running artifact.** Run
   `HSTACK_MIGRATE_STATUS_CMD=… HSTACK_SMOKE_CMD=… scripts/deploy-check.sh <expected_sha> <container> <health_url>`.
   It compares the image label `org.opencontainers.image.revision` with the SHA, prints the
   container start time, checks health, migrations and the smoke command. Check the start
   time is after the deploy start: the service was recreated, not restarted on the old
   image. Without containers, use the equivalents: a version endpoint or build stamp that
   reports the SHA, the process start time, the migration status command.
   Gate: the script prints `OK deployed <sha>` and the start time is after the deploy
   start; else FAIL.
4. **Smoke journey on the environment.** Run the project verify skill in remote mode against
   the environment URL: doctor (running build = expected SHA), then one cross-role round
   trip from the feature map. On staging and production use only read-only journeys
   (doctor plus pages that write nothing); never create test data there.
   Gate: PASS with evidence.
5. **Mark the shipped PRs.** For each one, the comment `deployed: <env> <sha12>` with a
   link to the evidence. Post it with `gh pr comment <n> --body-file` when
   `outward_actions` allows `pr-comment`; otherwise write the comments to
   `<state_dir>/outbox/deploy-<env>-<sha12>.md` and list them for the human. Record
   `<state_dir>/deploys/<env>.json`: `{sha, at, stage, prs, result, evidence}`.
   Gate: every shipped PR is marked or drafted, and the record is written.
6. **On FAIL, stop and route.** Never redeploy in a loop. SHA mismatch: stale build, bring the
   host checkout to the SHA (gotcha 1) and redeploy once. Pending migrations: apply them only through the
   project's deploy script and only under the same authority, else a card. Smoke failure:
   a defect, `debug` on the deployed SHA; roll back on dev only if the project script
   supports it and authority allows. Staging or production: a blocking card for the human
   with the evidence, nothing else.
   Gate: the failure is reported with its evidence and owner.

## Gotchas
1. If the deploy host builds from its own checkout, prove it is at the expected SHA
   (`git rev-parse HEAD` on the host) before building; a stale checkout silently ships old
   code.
2. Images must be built with `--label org.opencontainers.image.revision=<sha>`. No label
   means step 3 proves nothing: FAIL, not PASS.
3. A green health endpoint proves the process answers, not that it is the new build.
4. In zsh, write refspecs as `"${sha}:refs/heads/<b>"`: `$sha:r…` reads as a modifier.
5. Never mix two stages in one deploy. The next stage waits for this one's check, and for
   its QA verdict when the project has external QA.

## Output
- `<state_dir>/deploys/<env>.json` and the evidence of steps 3 and 4.
- PR comments, or drafts in `<state_dir>/outbox/`.
- One line to the orchestrator, in `lang`:
  `[<stage> · deployed <env> · PASS|FAIL] @<sha12>: <reason>`.

## Cost
Cheap: one script and one journey. Heavier when the smoke journey spans several roles or
when a FAIL needs a stale-build investigation.
