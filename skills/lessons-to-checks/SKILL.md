---
name: lessons-to-checks
description: 'Use when an agent repeats a mistake, the human corrects an agent, at a retro, or for the weekly numbers. Turns each mistake seen twice into a check at the highest level that works, proves it fails on the past mistake, prunes replaced prose. Triggers: "this keeps happening", "retro", "ça recommence", "fais que ça n''arrive plus".'
---

# Lessons to checks

Changes the repo so the next agent cannot make a mistake the last ones made. Assume every
contributor is an agent that sees only the files it opened, copies the nearest example,
and takes the shortest path that compiles. A lesson stored as a memory line or a rule in
prose gets re-learned; a lesson stored as a type, lint, test or hook does not. Also
produces four weekly numbers that say whether the factory is getting better.

## When not to use
- A one-off bug with no pattern: use `debug`.
- Mid-delivery, to change the pipeline itself: only add checks now; method changes wait
  for the retro after delivery.
- Catching the human up on the week: use `catch-up` (it reports the numbers this skill
  writes).

## Steps

1. **Collect candidates from cheap, local sources.** Human corrections in this session;
   `git log --since=<window>` for reverts and `fix:` commits; review findings and QA failure
   tags in `state_dir`; comments that explain a workaround; rules in CLAUDE.md that were
   broken anyway. Reading past transcripts is opt-in (the human asks), limited to the
   current project's own transcript folder, never across projects. With many sources,
   give each to its own subagent that returns one line per candidate with an evidence
   pointer.
   Gate: PASS when each candidate has at least one evidence pointer (commit, PR comment,
   card, correction quote).

2. **Group into classes.** A class counts once it happened twice. A human correction of a
   rule that is already written down counts as a repeat at once: the rule exists and
   nothing enforces it.
   Gate: PASS when each kept class has two or more evidence pointers; drop the rest
   (note them as candidates in the rule table's watch list).

3. **Pick the highest level that works**, in this order:
   architecture > type > lint > test > hook > doc. Examples and how to build each are in
   `references/levels.md`. Docs and agent rules are last and only for judgment calls:
   nothing fails when an agent skips them.
   Gate: PASS when each class has a level and one sentence on why a higher level does
   not work.

4. **Build one check per class, in its own worktree, one commit each.** Give each class
   to its own worker (`templates/agent-brief.md`). A lint's error message names the file,
   type or function to use instead. If the bad pattern is already common, fail only on
   new additions. Exceptions sit on the offending line with a reason, an expiry date and
   a human's approval. Wire the check into `gate_cmd` so the same command runs locally,
   in the Stop hook and in CI.
   Gate: PASS only when the check FAILS on the real past mistake (replay the bad commit
   or diff in a scratch worktree) and PASSES on current HEAD. A check that never failed
   on a real case is a draft.

5. **Update the rule → enforcer table and prune prose.** Keep the table in CLAUDE.md (or
   `.hstack/rules.md` linked from it; format in `references/levels.md`). Delete every
   prose line the new check now enforces: no duplicate prose beside a check. Drop a rule
   once its mistake cannot happen. Keep CLAUDE.md under 200 lines.
   Gate: PASS when each new check has a table row and no prose restates it.

6. **Write the weekly numbers.** Run `scripts/weekly-metrics.sh` for the fix-commit share,
   then read from `state_dir`: QA failure rounds per stage, failures tagged plan or data,
   and lead hours (time the human spent on decisions, demos and reviews). Compare with
   last week.
   Gate: PASS when `<state_dir>/metrics/<yyyy-ww>.md` holds the four numbers and the
   change since last week; a number you could not measure is written as "unknown", never
   guessed.

## Output
- One commit per class: the check, its proof (the command and the failing output on the
  past mistake), the table row, the pruned prose.
- `<state_dir>/metrics/<yyyy-ww>.md` with the four numbers.
- Reply: each class with its evidence, the level picked and why a higher one did not
  work, the proof command, and the numbers. Human-facing parts in `lang`.

## Cost
Medium. One worker per class plus the proof run. Heavier when the right level is
architecture (a refactor through the refactor playbook) or when the past mistake must be
rebuilt to prove the check.
