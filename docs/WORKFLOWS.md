# Workflows

How work moves through hstack, from an idea to production, and who does what at each
step. The router (`skills/hstack`) picks one of these paths; each step names the skill
it runs.

## Cast

| Role | Who | Does | Never does |
|---|---|---|---|
| **Lead** | the human | agrees scope with the client, answers decision cards, watches the demo, deploys staging and prod | reads code (unless they want to) |
| **Orchestrator** | the main Claude session with the `hstack` skill | plans, cuts work into units, spawns agents, judges results, merges and deploys dev if policy allows, writes the summaries | bulk reading or coding itself, touching prod |
| **Spec writer** | a subagent (`hstack-worker`) | writes acceptance scenarios and the QA plan | codes the batch it specified |
| **Worker** | `hstack-worker`, own worktree | builds one batch or one fix | merges, deploys, asks the human |
| **Reviewer** | `hstack-reviewer`, fresh, read-only | reads spec + diff, returns findings | sees the author's narrative |
| **Verifier** | `hstack-verifier`, fresh, cannot edit source | runs the gates and scenarios at an exact SHA, says PASS / FAIL | verifies code it wrote |
| **QA** | an external tester, a QA agent, or a scripted E2E run | plays the frozen plan on dev | is the only gate |

## The main path: a feature from idea to production

```mermaid
flowchart TD
  A[Idea / client request] --> B[intake: scope IDs + decision cards]
  B --> C[dependency register]
  C --> D[acceptance scenarios, approved, FROZEN]
  D --> E[plan: ordered batches, seams, risk]
  E -->|lead's go| F[build-batch x N, one worker each]
  F --> G[review: fresh reviewer]
  G --> H[verify-change: PASS at SHA]
  H --> H2[converge: anything agreed but unbuilt?]
  H2 -->|missing| F
  H2 --> I[integrate-and-deploy: dev + deploy-check]
  I --> J[QA plays the frozen plan]
  J -->|failures| K[qa-loop: triage code/plan/data]
  K -->|code| L[bug-fix] --> G
  K -->|plan/data| J
  J -->|stage valid| M[release-readiness: runbook, env diff, notes]
  M --> N[30-min demo to the lead]
  N --> O[Lead deploys staging, then prod]
  O --> P[field feedback] --> A
  O --> Q[retro: lessons become checks]
```

| # | Step | Skill | Who | Gate to move on | Lead's time |
|---|---|---|---|---|---|
| 1 | Restate, tie to scope IDs | `scope-and-decisions` | Orchestrator | every item has a scope ID; out-of-scope → "needs agreement" card | — |
| 2 | Decision cards | `scope-and-decisions` | Orchestrator → Lead | no blocking card open | a few taps a day |
| 3 | Dependency register | `dependency-register` | Orchestrator | every outside input has an owner | — |
| 4 | Acceptance scenarios | `acceptance-scenarios` | Spec writer → Lead | lead approved the 5–8 sentence card; `FROZEN` | ~10 min per stage |
| 5 | Plan | `plan-batches`, `architect`, `understand` | Orchestrator + readers | dependency order, risk flags, pilot first; lead's go | one card |
| 6 | Build | `fan-out` + `worker.md` | Worker per batch | `gate_cmd` green (hook), proved on the real surface | — |
| 7 | PR | `open-pr` | Worker | How to test present; draft until verified | — |
| 8 | Review | `review` (tier 1; tier 2 + `blast-radius` if risky) | Reviewer | no blocking finding, ≤ 2 rounds | — |
| 9 | Verify | `verify-change` | Verifier | PASS on head SHA | — |
| 9b | Converge | `converge` | fresh reader | every scope ID and scenario is built; missing work appended as batches | — |
| 10 | Integrate + deploy dev | `land`, `deploy-check` | Orchestrator (if `authority.dev` allows) or Lead | running SHA = expected, smoke passes | 0 or one click |
| 11 | QA | QA, then `qa-triage` | QA + Orchestrator | batch valid AND scripted E2E green | — |
| 12 | Fix loop | `debug` → back to 8 | Worker | test red before, green after; 3rd failure → card | only on escalation |
| 13 | Release readiness | `release-readiness`, `dependency-register`, `converge` | Orchestrator + fresh reader | register closed, no env gap, QA green on release SHA | — |
| 14 | Demo | `release-readiness` (demo script) | Lead | lead is satisfied | 30 min |
| 15 | Staging, prod | `deploy-check` (read-only) | **Lead only** | expected SHA live, smoke passes | the deploy |
| 16 | Retro | `lessons-to-checks`, `catch-up` | Orchestrator | each repeated mistake is now a check | 5 min read |

`checkpoint` runs whenever work pauses or resumes. `catch-up` runs whenever the lead
comes back.

## Environments

| | dev | staging (pre-prod) | prod |
|---|---|---|---|
| Who deploys | `authority.dev`: the orchestrator behind every gate, or the lead | the lead | the lead |
| Before | verify-change PASS on the SHA, previous stage validated | QA green on the release SHA, runbook, env diff clean, demo done | staging validated, backup taken |
| After | `deploy-check`, a `deployed: dev <sha12>` comment on each PR, QA is triggered | `deploy-check` read-only | `deploy-check` read-only |
| Rhythm | one stage at a time | one release at a time | one release at a time |

## Use cases (mapped journeys)

**1. New feature from a client request.** `intake` → `plan` → `build-batch` × N →
`integrate-and-deploy` → `qa-loop` → `release`. The lead's touch points: scope cards,
the scenario card, the demo, the prod deploy.

**2. Bug reported in production.** `bug-fix` (reproduce on a prod-like surface, fix
the family, failing test first) → `integrate-and-deploy` → targeted QA replay →
`release` with a short runbook. If it touches data, money or permissions: tier 2 review.

**3. QA rejected a stage.** `qa-loop`: tag each failure before touching anything.
Code → `bug-fix`, plan or data → fix and rehearse locally, then ask for a replay of the
failed tests only. Third failure on one batch → a card for the lead.

**4. Hotfix under pressure.** `quick-change` if it is contained, else `bug-fix` with
the focused-fix exception. Never skip `verify-change` and `deploy-check`; they are what
makes speed safe.

**5. UI redesign.** `prototype` (2–3 variants on screen, high-res screenshots) → the
lead picks in the design review (never a blocking card) → `plan` with a shared base of
tokens and components scaffolded before fan-out → `build-batch`.

**6. Refactor or tech debt.** `refactor`: pin behavior first, subtract, migrate callers
and delete the old API in one wave, revert if reader load did not drop.

**7. Dependency or framework upgrade.** `plan` (one batch per breaking area) →
`build-batch` with the full suite as gate → `blast-radius` on anything that claims
"nothing else uses this".

**8. Unattended run (night, weekend).** `templates/preflight.md` first (done,
proof, limits, stop conditions), then `pause-resume` checkpoints per batch, no prod, no
migrations unless the lead wrote it down, `catch-up` waiting for the lead at the end.

**9. Adopting an existing repo.** `init` → make the base green (batch 0) →
`verify-app` to give the project a driveable verify skill → first feature through the
main path with one pilot batch before any fan-out.

**10. "How does this work?"** `investigate`: subagents read, the orchestrator answers
with citations, no code changes.

**11. Weekly upkeep.** `gardening`: readers scan for stale CLAUDE.md lines, duplicated
logic, dead flags, over-mocked tests and flaky tests; small no-behavior-change batches
fix them; repeated causes become checks.

**12. The same mistake twice.** `retro` / `lessons-to-checks`: turn it into a type,
lint, test or hook that fails on the old mistake. Delete the prose rule it replaces.

## Extending a workflow for one project

Project-specific steps (a named server, an external tester, a ticket tracker) never go
in hstack. Put them in the project's `.hstack/playbooks/<name>.md`:

```markdown
---
extends: integrate-and-deploy
when: Deploy a stage to our dev server.
---
- **After** "Deploy (project script), then" Run ./deploy/dev.sh, then deploy-check.
- **Before** "Collect verdicts" Read the tester's results from <where they land>.
```

`node <plugin>/skills/hstack/scripts/check-playbooks.mjs` fails when an anchor no longer
matches a step after an hstack upgrade.
