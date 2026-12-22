# Cutting work into batches

## Size: one goal, one worker, one brief
- A batch is one PR with its own evidence and ONE user-facing goal. A worker builds it
  from its card plus file pointers; card + plan section stay under ~1,600 tokens
  (`check-plan.py` estimates it). Below a few hundred tokens the brief is usually too
  vague to build without guessing; above 1,600 the worker's context rots.
- Count goals, not verbs: a goal is something that could be reviewed, tested and merged
  as its own PR. Layers of one goal (data, server, screen) stay together.
- Rough limits (heuristics, not rules): under ~400 changed lines, under ~10 files,
  one migration range, one stage. Past that, split.
- If the brief needs "and also", or two scope items that can ship apart, it is two
  batches.
- Small batches keep each worker's context small and each failure traceable to one PR.

## Thin slices, not silos
- A slice delivers one journey end to end: data, server, interface, permissions, for
  every role that journey involves. It can be shown and tested on its own.
- Silos (all the data layer, then all the screens; or one role at a time) meet for the
  first time in QA, where every seam fails at once.
- Keep only one slice ahead of the one in QA. More open work in parallel means more
  rework when the slice in QA fails.

## Big stories start with a tracer bullet
A story (one scope ID) that needs 3 or more batches starts with a tracer: the thinnest
path through every layer the story touches, working end to end, with the real
interfaces. Later batches widen it. The tracer is usually the pilot. Mark it
`"tracer": true`; the checker fails a big story whose first batch is not one.

## Interfaces are decided in the plan
Write each batch's `interfaces.produces` with exact signatures before anyone codes, and
copy them into the consumers' `interfaces.consumes`. A worker sees only its own card:
the Interfaces block is how it learns the names its neighbours use. Two batches may run
in parallel on a shared interface only if the consumer is marked `contract:` and the
producer lands first.

## Pre-flight conflict table
Before fan-out, every pair of batches sharing a file or an interface gets one row:
sequential (a dependency path exists) or parallel (contract only). A pair sharing a
file with no dependency path is a FAIL: chain it or split the file. `check-plan.py`
prints the table; paste it into `plan.md`.

## Foundations first
Put these before the journeys that use them, in their own small batches:
1. data model and migrations the slices share;
2. roles, permissions and access rules;
3. the shared base parallel workers reuse: shared types, design tokens and components,
   a test database helper that really evaluates queries, fixtures from the generator;
4. one canonical module per seam, with the structural test or lint that forbids
   re-implementing it (from the `architect` sketch).
A journey deployed before the role it needs gets tested with a stand-in role, and the
real role never gets covered.

## Pilot before fan-out
- The pilot is the first thin slice. It goes through build, review, verify, deploy and a
  QA verdict before any second worker starts.
- The pilot shakes out the pipeline itself: brief template, fixtures, gate command,
  deploy check, QA handoff. Fix those once, then fan out.

## Owned files and shared state
- Each batch lists the files and folders it owns (globs). Two batches that can be open
  at the same time never own the same file; if they must, chain them with `depends_on`.
- Migration ranges are reserved per batch so two workers never pick the same number.
- Anything shared at run time (test database, ports, output folders) is separated per
  worker before anyone thinks of a lock. A sentence in a brief is not a lock.

## Seams and risk
- Seams: places where separately built parts meet (policy `seams`, plus any found while
  planning): data one part writes and another reads, a status lifecycle, roles × screens,
  computed values feeding a report or export.
- `risk_tags`: the policy `risky` areas the batch touches (data, money, permissions,
  schema, migrations, auth by default).
- `risk = at-risk` when `seams` or `risk_tags` is non-empty. At-risk batches get a
  `blast-radius` pass in review.

## Every batch starts fresh
Workers branch from the current head of `base_branch` when they start, not from a branch
cut days earlier. Long-lived drafts stacked on an old base swallow each other and can
undo earlier fixes when merged.
