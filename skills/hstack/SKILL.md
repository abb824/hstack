---
name: hstack
description: 'Use at the start of any task in a repo that adopted hstack when it spans more than one file, more than one PR, a risky area, or runs unattended; or on /hstack. Picks the playbook, splits the work into small units for subagents, and keeps the human at decision points only. Triggers: "use hstack", "run the factory", "lance hstack", "prends cette demande", "de l''idée à la prod".'
---

# hstack

The router. It turns a request into a playbook, cuts the playbook into small units,
gives each unit to a subagent, and checks every result at a gate. You, the session
that loaded this skill, are the **orchestrator**: you plan, route, judge and talk to
the human. You do not do bulk reading or writing yourself.

## Hard rules (keep these even after context compaction)
1. One unit = one subagent with a short brief; you read reports, not transcripts.
2. One writer per area: units that touch the same files or interfaces run in sequence.
3. A gate passes only on a run at an exact SHA, judged by an agent that did not write it.
4. The human is asked only by batched decision cards, in policy `lang`.
5. No production, no secrets, no shared-branch force-push, no gate loosening, ever.
6. Stop and send a card when the run hits `max_agents_per_run` or a policy cost cap.

## When not to use
- A one-line edit, a question, a contained change with an obvious test: use the
  `quick-change` playbook directly, or just do it.
- Anything that needs production access: that stays with the human.

## Start (every time)
1. Read `.hstack/policy.md` if it exists (else the defaults in `policy.example.md`
   next to this file). Note `lang`, `authority.*`, `risky`, `max_open_batches`, `gate_cmd`.
2. Read the project state: CONTEXT.md, TODO.md, `.hstack/state/` (only what you need).
   If batches are `building`, `in_review` or `blocked`, resume them by status before
   starting anything new (`checkpoint`).
3. Restate the goal in one sentence and the smallest change that meets it.
4. Pick ONE playbook from the table, open `playbooks/<name>.md`, copy its steps into
   the task list. A step you skip stays listed as `skip: <reason>`.
5. If `.hstack/playbooks/` exists, run `node <this folder>/scripts/check-playbooks.mjs`
   from the repo root and apply the project's extensions at their anchors.

## Pick the playbook
| The request is… | Playbook |
|---|---|
| a contained change, nothing risky | `quick-change` |
| a new feature, client feedback, an idea | `intake` → `plan` → `build-batch` (per batch) |
| a bug, unknown cause | `bug-fix` |
| verified PRs to put on dev | `integrate-and-deploy` |
| "is everything we agreed actually built?" | `converge` (skill) |
| tester or QA results to process | `qa-loop` |
| going to staging or production | `release` |
| "how / why does X work" | `investigate` |
| restructure without behavior change | `refactor` |
| a design or technical fork | `prototype` |
| stopping, resuming, unattended run | `pause-resume` |
| end of a stage, a repeated mistake | `retro` |
| weekly upkeep: stale docs, duplication, dead flags | `gardening` |

The full path of a feature, with who does what at each step: `docs/WORKFLOWS.md`.

## Divide and conquer (how every playbook runs)
- One unit = one subagent = one short brief (`templates/agent-brief.md`, under 3,000
  characters). Spawn the plugin's agent types: `hstack:hstack-worker` (writes, own
  worktree; switch it to the start SHA in the brief), `hstack:hstack-reviewer`
  (read-only, gets a review package path from `fan-out/scripts/review-package.sh`),
  `hstack:hstack-verifier` (runs gates and the app, never edits source),
  `hstack:hstack-reader` (research). If those types are unavailable, start the brief
  with `Read <absolute path of this folder>/worker.md before anything else.`
- Name at most two skills per step in a brief: more skills at once help less.
- Briefs carry pointers (files, SHAs, scope IDs), never pasted content.
- Subagents return a short report (worker.md format). Read the report, not their
  transcript. Open a diff only to judge it.
- Independent units run in parallel, each in its own worktree. Units that touch the
  same files run one after the other.
- Model: policy `models` (default: same as this session; never silently smaller).
- Fresh subagent for each new unit or fix round, with the original brief plus what
  changed. Resume an old one only when its worktree or running process is needed.
- Keep yourself small: delegate bulk reads, searches, logs and test output.

## Gates
- A gate passes only when something ran on the real artifact at an exact SHA and an
  agent that did not write the code says PASS. Your own review, CI alone and a
  worker's self-report are not verdicts.
- If no independent reviewer can run, the gate stays closed: record
  `BLOCKED: independent review` and continue with work that does not depend on it.
- No gate is ever loosened by an agent. Loosening (skipping a check, raising a cap,
  merging red) is a decision card.

## The human
- Ask only through decision cards (`scope-and-decisions`): batched, recommendation
  pre-selected, blocking only for data, money, permissions, scope, irreversible.
- Everything the human reads is in policy `lang`, plain words, phone-readable.
- Notify at decision points, blocked batches, stage done, ready to demo. Never
  progress spam. Use `catch-up` when they come back.
- Outward actions (chat, tickets, e-mails) follow `outward_actions`; default ask.
- Merges and deploys follow `authority.*`. Staging and production are human.

## Principles
`principles.md` next to this file, read on demand. The first two decide most things:
divide and conquer, guard the context window.

## Output
The playbook's result, a short report in `lang` (what changed, evidence, what waits
on the human with your recommendation), updated state files, and a closing
**Rulings I made** list: every choice you made without asking, with why and the cost
if it is wrong, so the human can reverse any of them.

## Cost
Cheap for `quick-change`. A feature batch costs one worker, one reviewer, one
verifier. Heavier review tiers and races only where the playbook says.
