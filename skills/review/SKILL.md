---
name: review
description: 'Use when a batch or fix is code-complete, or a stage is about to deploy. Fresh reviewers get the spec and the diff, never the author''s story; one triage agent checks each finding at its line and grades it; fix rounds are capped. Heavier tiers only for at-risk batches or on request. Triggers: "review this", "review the PR", "relis la PR", "fais une revue", "revue de code".'
---

# Review

Produces a verdict on a diff at an exact SHA, from agents that did not write it. Tiers
keep cost in proportion to risk: one fresh reviewer is the default. Reviewers trace the
code before they read what the author claims, and they report findings without a grade:
one triage agent checks every finding at the cited line and grades it, because a reviewer
lacks the context to grade and over-reporting makes people stop reading.

## When not to use
- Before the code is complete: shape questions go to `architect`.
- To prove it works on the real surface: that is `verify-change` (review reads, verify runs).
- Feedback from humans or bots already on an open PR: use `babysit-pr`.

## Steps
1. **Frame, pick the tier and the specialists.** Scope = the batch's spec (scope IDs,
   frozen acceptance scenarios, plan entry) and the diff from the merge base to the head SHA.
   - Tier 1 (default): one reviewer.
   - Tier 2: the risk tag matches policy `risky`, the diff touches a named `seam`, or
     the code enforces a data, money, permission or security invariant.
   - Tier 3: the human asks, or after an incident, for the batches near it.
   Match the diff's paths against the trigger table below. If `<state_dir>/reviews/`
   already holds a file for this batch, its triage log is reused (step 5).
   Gate: PASS when spec pointers, head SHA, base SHA, tier and specialists are written down.
2. **Tier 1: one fresh reviewer.** Spawn one subagent (model per policy `models`) with
   the tier 1 brief in `references/reviewer-brief.md`: pointers to the spec and the diff
   range, never the author's chat or earlier verdicts. It traces the code first, answers
   `references/seam-checklist.md`, runs `references/cleanup-pass.md`, and only then reads
   the PR body and plan claims (`references/lenses/claims-check.md`). Where `/code-review`
   and `/security-review` exist, it runs them first and folds their findings in.
   In the same message, spawn one subagent per triggered specialist, **at most 2** in
   tier 1 (`references/specialists/<name>.md`).
   Gate: PASS when each agent returned findings (or "none") with `path:line` and
   evidence, no severity, and the seam checklist is answered item by item.
3. **Tier 2: add lenses, in parallel with step 2.** In the same message also spawn:
   `blast-radius` on the diff; the quality lens (`references/reviewer-brief.md`);
   `references/lenses/verification-gap.md`; and, when the scope IDs carry the lead's or
   client's verbatim words (`<state_dir>/intake.md`, the ticket),
   `references/lenses/intent-alignment.md`. Every triggered specialist runs (no cap).
   Gate: PASS when the safety fact is proven or marked `unproven` (unproven = blocking).
4. **Tier 3: adversaries.** Two or three adversaries, each in its own worktree at the
   head SHA (adversary brief in `references/reviewer-brief.md`), each proving a break with
   a runnable command. Gate: PASS when every adversary returned commands and outputs.
5. **Triage (one subagent).** Append every agent's returned findings, verbatim, to the
   review file under `## Raw findings`, then spawn one triage subagent with
   `references/triage.md` and the file path. It reuses logged rows (`carried`), checks
   each new finding at the cited line, reruns adversary commands, and grades it
   `blocking | fix-before-deploy | minor | false | maybe-false`. Every finding keeps a row.
   Gate: PASS when every finding has one row with a grade and its evidence, disproof, or
   what to check.
6. **Fix rounds (cap 2).** Open `blocking` and `fix-before-deploy` rows go to a fixer
   with the review file path; minors are fixed in the same PR if cheap, else `dropped`.
   Round 1 resumes the author worker when the harness can message it, else a fresh worker.
   Round 2 is a fresh worker (a stronger model only if policy `models` allows). After each
   round a fresh reviewer checks the fix delta only (`references/triage.md`, re-review).
   At the cap, rule on what is still open: park non-load-bearing rows with a written
   ruling; only load-bearing rows become a decision card (`templates/decision-card.json`).
   Gate: PASS when no `blocking` row is open. BLOCKED on a load-bearing card.

### Specialist triggers
A specialist runs when the diff touches one of its paths, or the batch's risk tag names
one of its areas. A policy `risky` entry may also be `<glob>: <specialist>` to pin a
project path. Tier 1 picks at most 2, in table order.

| Specialist | Diff paths (examples) | `risky` areas |
|---|---|---|
| `data-migration` | `**/migrations/**`, `*.sql`, schema or ORM model files, backfill scripts | data, schema, migrations |
| `security` | auth, session, roles, permissions, middleware, uploads, webhooks, crypto, input parsing | auth, permissions |
| `state-machines` | a status or kind enum, its transitions, approval, invitation or queue handlers | (seam: status lifecycle) |
| `api-contract` | routes, controllers, handlers, OpenAPI or GraphQL schema, event or webhook payloads, SDK | api |
| `reliability` | jobs, crons, queues, retries, outbound clients, multi-step writes, calculations | money |
| `performance` | queries in loops, list endpoints, indexes, caches, frontend bundles or render paths | (none) |

### Stage review (before a stage deploys)
PR-by-PR review misses conflicts spread over many files. Before a stage of several PRs
deploys, rebuild the waiting PRs on the current `base_branch` in deploy order and run the
full suite after each (`references/stage-review.md`). Its findings go through the same
triage; the fix wave is **one** fix subagent with the full list, never one per finding.
Gate: PASS when every PR in the stack has a green full-suite run on the stacked SHA.

## Output
- `<state_dir>/reviews/<batch>-<head-sha>.md`: tier, head and base SHA, specialists run,
  seam checklist, `## Raw findings`, `## Triage log` (one row per finding, see
  `references/triage.md`), `## Rulings` (parked rows: what, why, cost if wrong).
- One line on the PR: verdict, SHA, open rows per grade (details in the file).
- Rulings are copied to the run report under "Rulings I made"; nothing is parked silently.
- A verdict is void when the head SHA changes; re-review only the delta, reusing rows.

## Cost
Tier 1: cheap (one reviewer, up to 2 specialists, one triage). Tier 2: medium (four to
six agents in parallel). Tier 3: heavy (adversaries plus reruns); never by default.
Stage review: medium, mostly test time. Each fix round adds one fixer and one re-review.
