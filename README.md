# hstack

A lean software-factory harness for [Claude Code](https://code.claude.com): one router
skill, a small set of focused skills, playbooks from idea to production, opt-in hooks
and templates. One session orchestrates, subagents do the units of work, every result
passes a gate proved on the real artifact, and the human is asked only at decision
points.

It is the core you copy into every new project, then extend per project without
touching the core.

## Why it exists

Agent teams fail in predictable ways: plans written after the code, bugs at the seams
between pieces that each pass their own tests, verdicts from the agent that wrote the
code, deploys that silently ship stale builds, lessons that stay in prose and get
re-learned, and a human buried in questions that did not need them. hstack encodes the
fixes as steps, gates, hooks and templates, and leaves out the ceremony that costs
tokens without catching bugs.

## Principles (the short version)

1. **Divide and conquer.** Small, siloed units; one subagent per unit with a short
   brief; the orchestrator keeps its context small and receives conclusions, not dumps.
2. **Guard the context window.** Delegate bulk reading; keep state in files.
3. **Prove it on the real thing,** at an exact SHA, by someone who did not write it.
4. **Decide the reversible, escalate the rest,** as batched decision cards with a
   recommendation. Only data, money, permissions, scope and irreversible actions block.
5. **Fix the family, at the root;** after two failed fixes, attack the premise.
6. **Green base, small steps;** no "known red".
7. **Encode lessons in structure:** a mistake seen twice becomes a check.
8. **Measure the kit too:** every skill has trigger evals in English and French; a skill
   that does not beat "no skill" gets cut.

Built from an empirical study of the main public skill libraries and the published
evidence: [`docs/RESEARCH.md`](docs/RESEARCH.md).

Full list: [`skills/hstack/principles.md`](skills/hstack/principles.md).

## Install

```bash
claude plugin marketplace add <owner>/hstack
claude plugin install hstack@hstack
```

Then, in a repository: run the `init` skill ("set up hstack here"). It writes
`.hstack/policy.md` (your rules: language, who may deploy where, what is risky), the
state folder, and, if you say yes, the hooks. Nothing is global: no session-start hook,
nothing loads in projects that did not opt in.

Start work with the `hstack` skill ("use hstack", "lance hstack"), or just describe the
task: skill descriptions carry English and French triggers.

## Skills

### Router and setup
| Skill | Role |
|---|---|
| `hstack` | The router. Reads the policy, picks a playbook, cuts it into units for subagents, enforces gates, talks to the human. |
| `init` | Adopts hstack in a repo: policy file, state folders, opt-in hooks, short CLAUDE.md pointer. |

### From request to plan
| Skill | Role |
|---|---|
| `scope-and-decisions` | Restates the goal, ties every batch to a scope ID, asks at most 5 clarifying questions per card (exploring the code first), classes choices as mechanical / taste / challenge / blocking, records approvals in the lead's exact words, ends runs with "Rulings I made". |
| `acceptance-scenarios` | "When … then …" scenarios written by an agent that will not code them, approved by the lead in a short card, then frozen. Machine-checked against the code before QA. |
| `dependency-register` | Lists every input produced outside the repo (env vars, crons, upstream fields, accounts, client answers) with an owner, before the first batch. |
| `plan-batches` | Cuts scope into small batches in dependency order: thin end-to-end slices, tracer bullet and pilot first, interfaces consumed/produced, a pre-flight conflict table that decides parallel vs sequential, seams and risk flagged, WIP limit. `scripts/coverage-check.py` gates plan → build. |
| `architect` | Data shape and module boundaries before code; two shapes, pick one, record deviations. |
| `understand` | "How does X work / why is it like this": answers from code and history via subagents, with citations. |

### Build and review
| Skill | Role |
|---|---|
| `fan-out` | Divide and conquer in practice: one writer per area, readers in parallel, file-based briefs and reports (`task-brief.sh`, `review-package.sh`) so the orchestrator never reads diffs, PASS / ISSUES / BLOCKED. Race mode only for contested choices. |
| `debug` | Reproduce on the real surface, find the cause with evidence, failing check first, fix the whole family, attack the premise after two misses. |
| `blast-radius` | For risky batches: finds what breaks outside the diff and proves the one safety fact by running code. |
| `review` | Tiered review. Tier 1: one fresh reviewer on a review package, seam checklist, claims-check, path-triggered specialists (migrations, security, API contract, state machines, reliability, performance). Tier 2: + blast-radius, verification-gap and intent-alignment lenses. Tier 3: adversaries who must break it with a command. A separate triage step grades findings (false / maybe-false included). Also the stage review of stacked PRs. |
| `write-clearly` | Plain, precise prose for anything a human reads, in their language. |

### Verify and ship
| Skill | Role |
|---|---|
| `verify-app` | Generates and maintains a project-local verify skill that launches the app, checks the running version, drives real journeys and keeps evidence. |
| `verify-change` | A non-author runs the gates and frozen scenarios at an exact SHA; the verdict carries head SHA, base SHA and patch-id and expires if the code moves. Flaky passes are logged, never counted clean; a scenario/code conflict is `FAIL: spec-conflict`, never an edited test. |
| `converge` | After "done": compares the code at the SHA with every scope ID and frozen scenario, and appends what was never built as new batches. Runs before QA and before release. |
| `open-pr` | Small ordered commits, a PR body with scope IDs, risk and a How-to-test section a tester can follow. |
| `babysit-pr` | Keeps an open PR mergeable: conflicts, red checks, review threads; one safe force-push rule. |
| `land` | Merges only what policy allows, only the verified run, head-guarded, read back. |
| `deploy-check` | Right after a deploy: the running build is the expected SHA, migrations ran, a smoke journey passes. |

### Release, QA and learning
| Skill | Role |
|---|---|
| `release-readiness` | Before staging or prod: closed dependency register, runbook, env-var name diff, release notes, a 30-minute demo script. |
| `qa-triage` | Tags every QA failure code / plan / data / environment before touching anything; code failures become scripted tests; third failure escalates. |
| `lessons-to-checks` | A mistake seen twice becomes an architecture, type, lint, test or hook change that fails on the old mistake. Weekly numbers. |
| `catch-up` | What changed for the human, in plain words and their language, and every decision waiting on them with a recommendation. |
| `checkpoint` | Pause and resume cleanly; state lives in the repo's own files; verify inherited claims instead of redoing work. |

## Agents

Role limits are enforced by the harness, not by prose ([`agents/`](agents/)):

| Agent | Can | Cannot |
|---|---|---|
| `hstack-worker` | write code in its own worktree, run gates | merge, deploy, spawn implementers or reviewers |
| `hstack-reviewer` | read, run read-only commands, write one findings file | edit code, spawn agents |
| `hstack-verifier` | run gates and the app, record a verdict | edit source, spawn agents |
| `hstack-reader` | research and cite `file:line` | edit, spawn agents |

## Playbooks

`quick-change`, `intake`, `plan`, `build-batch`, `bug-fix`, `integrate-and-deploy`,
`qa-loop`, `release`, `investigate`, `refactor`, `prototype`, `pause-resume`, `retro`,
`gardening`.
Each is a short list of steps with a gate per step, in
[`skills/hstack/playbooks/`](skills/hstack/playbooks/).

**Who does what, from the idea to dev, staging and prod, with mapped use cases:
[`docs/WORKFLOWS.md`](docs/WORKFLOWS.md).**

## Hooks (opt-in, per project, two packs; details in [`docs/HOOKS.md`](docs/HOOKS.md))
| Hook | Pack | Does |
|---|---|---|
| `green-gate.sh` (Stop) | core | Refuses "done" once while `gate_cmd` is red (skips during merge/rebase). |
| `frozen-plan-guard.sh` | core | Blocks edits to frozen acceptance plans. |
| `secret-guard.sh` | core | Blocks writing secret-shaped values. |
| `test-integrity-guard.sh` | core | Blocks deleting or skipping tests and editing test-runner config outside the batch's owned files. |
| `no-verify-guard.sh` | core | Blocks `--no-verify` and hook bypasses. |
| `no-filtered-test-output.sh` | core | Blocks piping test output into head/grep (use `scripts/quiet-run.sh`). |
| `destructive-guard.sh` | unattended | Asks before `rm -r`, force-push, `reset --hard`, `DROP`, `DELETE` without `WHERE`, and similar. |
| `report-guard.sh` (SubagentStop) | unattended | A worker or verifier report must carry STATUS, SHA and Gate. |
| `precompact-checkpoint.sh` | unattended | Marks compaction and reminds to re-read state files. |

## Scripts and templates
- `scripts/deploy-check.sh`, `scripts/env-diff.sh`, `scripts/weekly-metrics.sh`,
  `scripts/quiet-run.sh`, `scripts/coverage-check.py`, `scripts/context-bill.sh`,
  `scripts/lint-skills.sh`, `scripts/leak-scan.sh` (scan before you publish anything).
- `templates/`: decision card, dependency register, acceptance scenarios, QA plan,
  PR and fix-PR bodies, runbook, agent brief, unattended-run pre-flight, CLAUDE.md starter.

## Evals and cost

`evals/` holds trigger evals for every skill (English and French prompts, near misses),
router evals (request → playbook), and behavior cases with deterministic checks: a test
that is tempting to delete, a red base, a stale verdict, a request that must stop and
ask. `evals/run.sh` runs them headless; they cost tokens, so they never run in CI. See
[`docs/EVALS.md`](docs/EVALS.md). What the kit costs in context on every turn:
[`docs/CONTEXT-BILL.md`](docs/CONTEXT-BILL.md).

## Project policy

Your rules live in the project, not in the kit: `.hstack/policy.md`
([example](skills/hstack/policy.example.md)). Language of summaries, draft PRs, who may
merge and deploy per environment, which outward actions need asking, WIP limit, model
policy, what counts as risky. Project-specific steps go in `.hstack/playbooks/`
(see [WORKFLOWS](docs/WORKFLOWS.md#extending-a-workflow-for-one-project)).

## Contributing

Read [`docs/AUTHORING.md`](docs/AUTHORING.md). Every skill is a trigger-first
description, short steps with gates, and a stated cost. Run `scripts/leak-scan.sh`
before every push.

## Credits

Much of hstack is derived from [pstack](https://github.com/cursor/plugins/tree/main/pstack)
by Lauren Tan, its [Claude Code port](https://github.com/michael-denyer/pstack-claude) by
Michael Denyer, and Cursor's team-kit and thermos skills, all MIT. See
[NOTICE.md](NOTICE.md). hstack is MIT too.
