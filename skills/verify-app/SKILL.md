---
name: verify-app
description: 'Use when a project has no scripted way to launch and drive its app like a user, or its verify skill drifted from the app: generate or maintain `.claude/skills/verify/` (launch, doctor, accounts, drive, evidence, cleanup, feature map) and prove it by running it. Triggers: "make a verify skill", "the verify skill is stale", "crée le skill de vérification", "mets à jour le skill verify".'
---

# Verify app

Produces `.claude/skills/verify/`: a project skill that starts the real app, checks the
running instance is the build under test, drives user journeys (including round trips
between accounts of different roles), keeps evidence and cleans up. `verify-change` and
`deploy-check` drive the app through it, so a wrong verify skill makes every verdict wrong.
It is written for an agent reading it cold in the middle of a task. A verify skill that was
never executed is a draft, not a deliverable.

## When not to use
- To prove one change works: `verify-change` (it uses this skill's output).
- To check an environment right after a deploy: `deploy-check`.
- A working verify skill exists and the app's surface did not change: just use it.

## Steps
1. **Pick the mode.** `.claude/skills/verify/` exists (or a monorepo package has one):
   go to Maintain. Otherwise create it, in the package the user touches for a monorepo.
   Gate: for create, the base builds and starts as-is; else fix it as batch 0 or report
   BLOCKED with the exact error. A skill written against a broken base teaches wrong steps.
2. **Interview the repo, not the human.** Spawn read-only subagents in parallel, one per
   question, each returning at most 15 lines with file:line citations:
   Surface (what a user touches: web, API, CLI, mobile, desktop; which is primary);
   Run (documented dev command, ports, env var names, migrations, seed);
   Drive (existing harness first: e2e specs, PTY helpers, routes; then a generic recipe);
   Accounts (roles, and how a test user signs in on dev: a dev-only passwordless login or
   seeded users; by role, never credentials);
   Observe and isolate (what evidence exists; can two instances run side by side).
   Ask the human only what the code cannot show, in one batched decision card.
   Gate: every question answered with a citation or marked unknown.
3. **Generate the skill.** Write `SKILL.md` with frontmatter (`name: verify`, a
   description naming the app's surface and when to use it, no
   `disable-model-invocation`) and the sections in `references/generated-skill.md`:
   Launch, Doctor, Accounts, Drive, Evidence, Cleanup, Helpers. Real commands and real
   selectors from this repo. Doctor is read-only and reports the running build SHA.
   Gate: no placeholder left (`grep -nE '<[a-z_ -]+>' .claude/skills/verify/SKILL.md`
   is empty); every helper is executable and its invocation is shown in the body.
4. **Seed the feature map.** `features/README.md` plus one file per user-facing feature,
   the top 3 to 5 to start (from routes, commands, menus), in the shape of
   `references/feature-map-example/`. When the app has more than one role, add at least
   one round trip: role A acts, role B sees it and acts, A sees the result
   (`share-note.md` in the example). If the seed lacks a precondition, the journey fails
   and the reason goes in Gotchas. Never weaken a journey to make it pass.
   Gate: the index lists every file and every file has the four H2 sections.
5. **Prove it once, cold.** A fresh subagent that reads only the generated skill runs
   launch, doctor, one mapped feature (the round trip if there is one), evidence, cleanup.
   After cleanup the evidence must still exist. Run cleanup after every failed attempt
   too. If you proved it on a stand-in (a local stack for a remote one), list each setup
   step the stand-in did that the real target will not: those stay unverified.
   Gate: PASS when the loop ran from the skill text alone; fix and rerun otherwise;
   BLOCKED after 3 failed rounds, naming the failing step.
6. **Hand over** through `open-pr`, skill files only. Gate: PR open.

## Maintain
Edit only the verify skill's folder, never product code. Full pass: `references/maintain.md`.
1. Index hygiene: the README and the feature files match.
2. Source wave: one read-only subagent per feature file, in parallel (how it works now,
   drift with citations, one live recipe), plus one that sweeps recent churn for
   user-facing surfaces missing from the map (a concrete source path is required).
3. Live pass: you alone drive, every feature at least once; doctor before the first drive
   and after any failure.
4. Triage: wrong description, fix the map; works but the harness cannot drive it, fix the
   harness and drive it again; the app is broken, report a product gap (to `debug`),
   never paper over it in the map.
Outcome: `clean` (no PR), `changed` (one PR of proven fixes) or `blocked` (say what).

## Output
- `.claude/skills/verify/SKILL.md`, `features/README.md`, `features/<feature>.md`, helper
  scripts, in one PR.
- A short report: mode, outcome, features and round trips covered, evidence path of the
  proof run, unverified stand-in steps, product gaps found.

## Cost
Medium to create: about five small read-only subagents and one live run. Maintain: one
subagent per feature plus a live pass of every feature; heavier with many features, a slow
launch or many roles. Run maintain at stage close, not on every PR.
