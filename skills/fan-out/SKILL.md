---
name: fan-out
description: 'Use whenever work splits into units that can run alone (batches, audits, hypotheses, checks, research slices). Divide and conquer with one writer per area: typed subagents (worker, reviewer, verifier, reader), file-based briefs and reports, exact SHAs, a short STATUS block back. Triggers: "fan out", "parallelize", "spawn agents", "lance des agents", "découpe en sous-tâches", "parallélise".'
---

# Fan-out

Divide and conquer is the core rule of this kit. Split the work into small units, give
each unit to its own typed subagent, and keep only verdicts in the orchestrator. The
handoff is file-based in both directions: the brief points to a brief file, the worker
writes its full report to a report file, the reviewer reads a review package file. The
orchestrator passes paths and reads STATUS blocks, so its context stays flat however
long the run. It plans, briefs, judges and decides; it does not code, read diffs or keep
raw output.

**One writer per area, many readers.** Readers, reviewers and verifiers can run wide.
Writers that touch the same files or interfaces run one after the other.

Two modes:
- **Partition** (default): different units, in parallel or in dependency order.
- **Race**: the same unit given to 2 or 3 agents, then one result picked and improved.
  Only for a contested one-way door (`references/race.md`).

## Agent types (plugin `agents/`, spawn as `hstack:<name>`)
| Type | Does | Cannot |
|---|---|---|
| `hstack-worker` | builds one unit in its own worktree (`isolation: worktree`), writes the report file | spawn implementers or reviewers |
| `hstack-reviewer` | judges a review package against the spec, writes a findings file | edit, write source, spawn |
| `hstack-verifier` | runs gate, frozen scenarios and the app at one SHA, records the verdict | edit source, spawn |
| `hstack-reader` | read-only research, conclusions with `file:line` | edit, spawn |

All use `model: inherit` (policy `models` may override; never silently smaller).

## When not to use
- A handful of tool calls whose target you know: do it inline; a subagent costs more.
- A first run of a new pipeline: take one pilot unit all the way through first.

## Steps
1. **Split and check conflicts.** List the units: one deliverable, owned files or one
   output folder, the interfaces it consumes and produces, a done predicate, inputs.
   Foundations first (roles, data model, shared base, fixtures). Then write the
   **pre-flight conflict table** in the run file: one row per pair of units that share
   a file or an interface (`B-02 × B-04 · src/api/types.ts · sequential`). A shared
   file or interface makes the pair sequential (or re-split so ownership is disjoint);
   no row means parallel.
   Gate: PASS when the unit table and the conflict table exist and no two parallel
   writers share a file or interface.
2. **Cut the brief files.** For each plan batch run
   `${CLAUDE_PLUGIN_ROOT}/skills/fan-out/scripts/task-brief.sh -r <run> <state_dir>/plan.md <batch>`.
   It writes `<state_dir>/runs/<run>/<batch>-brief.md` (the batch plus the plan's
   Global Constraints) and prints only the path. Do not read it back.
   Gate: PASS when every unit has a brief file; exit 3 (missing or duplicate batch
   heading) is fixed in the plan, not worked around.
3. **Brief.** Fill `templates/agent-brief.md` per unit: brief file, owned files,
   `Neighbors:` (the units writing nearby and the interfaces they produce),
   `Tests covering your files:`, base branch and start SHA (green), gate command,
   `Report file:` (absolute path `<state_dir>/runs/<run>/<batch>-report.md`). Under
   3,000 characters, pointers only, no pasted history. It must stand alone.
   Gate: PASS when a stranger could do the unit with the brief and its files only.
4. **Spawn.** Launch all units the conflict table allows, in one message, in the
   background. Code units: `hstack-worker`, at most `max_open_batches` at once.
   Read-only units: `hstack-reader`, wider. Small same-shape edits go in one unit.
   Gate: PASS when every running unit has a row in the run table.
5. **Collect.** Each agent returns only its STATUS block (status, SHAs, gate, decisions
   others may rely on, open questions, report path). Record it in the run table; fold
   the decisions line into the run's decision log and point later briefs to it.
   Open a report file only to check one specific claim. A block missing its SHA or
   gate is respawned once; a second miss is a gap, never a pass. An agent that dies
   or hits its turn cap: continue with N-1, note it, re-split.
   Gate: PASS when every unit has a STATUS block or a recorded gap.
6. **Review and verify.** For each code unit run
   `${CLAUDE_PLUGIN_ROOT}/skills/fan-out/scripts/review-package.sh <start-sha> <head-sha> <state_dir>/runs/<run>/`
   It prints one summary line; hand the package path (never the diff, never the
   worker's story) to an `hstack-reviewer` per the `review` skill, then an
   `hstack-verifier` per `verify-change`. Never the author.
   Gate: PASS when each unit has a reviewer report and a verdict at its head SHA.
7. **Fix rounds and routing.** A fix round is a fresh `hstack-worker` with the same
   brief plus the findings file path; it appends `## Round <n>` to the same report
   file, which is the round's memory. Workers never merge or deploy and never spawn
   implementers or reviewers. Worker questions become decision cards, batched, with a
   recommendation. BLOCKED units get a re-split, a new brief or a card; never a silent
   retry loop.
   Gate: PASS when every unit is routed and the run table is current.

## Output
- `<state_dir>/runs/<run-id>.md`: the unit table (unit, agent type, worktree or output
  path, start SHA, status, end SHA, report path, next step), the conflict table and
  the decision log. It is the resume point after a restart or a compaction: re-read it
  on every wake.
- `<state_dir>/runs/<run-id>/`: `<batch>-brief.md`, `<batch>-report.md`,
  `review-<base7>..<head7>.diff`.
- One short consolidated report for the caller: the table, one line per issue, gaps
  and dropouts, and for a race the selection rule and the pick. No raw worker output.

## Cost
Cheap per unit, but it adds up: N agents cost N contexts. File handoff keeps the
orchestrator flat; sequential writers cost wall time, not tokens. Race mode roughly
multiplies the unit cost by N; keep it rare.
