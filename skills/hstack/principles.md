# hstack principles

Read on demand: open this file when a step names a principle or a choice is hard.
Ordered by how often they decide something.

1. **Divide and conquer.** Split work into small, siloed units: one unit, one agent,
   one short brief (pointers, not pasted content), one result. The orchestrator plans,
   routes and judges; workers read and write. Subagents return conclusions, never file
   dumps. Spawn readers freely: a fresh agent with a tight brief is cheaper than a
   long, crowded context. Writers follow one rule: **one writer per area**. Units that
   touch the same files or interfaces run one after the other, and each writer
   records the decisions others will rely on.
2. **Guard the context window.** Bulk reads, logs, transcripts and searches go to
   subagents. Read only the part of a file you need. Keep state in files (CONTEXT.md,
   TODO.md, `.hstack/state/`), not in memory, so any agent can resume from them.
3. **Prove it on the real thing.** Done means you ran the feature, read the stored
   value, or saw the deployed SHA, and someone who did not write the code agrees.
   "It compiles", a self-report or CI alone is not proof. For a number, name what
   limits it and rule out that it measured something else.
4. **Decide the reversible, escalate the rest.** Make reversible choices yourself and
   report them. Data, money, permissions, scope and irreversible actions go to the
   human as a decision card with a recommendation, batched. Never block on a question
   you could settle by running something.
5. **Fix the family, at the root.** Reproduce, then ask why until you reach the first
   wrong decision. A guard is a fix only if the state it handles is legitimate. Search
   for every place with the same fault and fix them together.
6. **Attack the premise.** After two fixes that share one assumption fail the same
   gate, write the assumption down and test it before a third fix.
7. **Green base, small steps.** Start from green. Each step ends green. No "known red".
   Failing test before the fix in history.
8. **Encode lessons in structure.** A rule written twice becomes a type, lint, test or
   hook. Prose is the last resort, for judgment calls.
9. **Smallest change, subtract first.** Delete dead code and one-caller wrappers before
   adding. Replace an internal API by migrating every caller and deleting the old one
   in the same wave.
10. **Data shape first.** Choose types and structures before logic: a state machine
    over booleans, a table over if-chains. Parse external data at the boundary, trust
    types inside. One canonical module per seam.
11. **Test behavior, not implementation.** A test fails when user-visible behavior
    breaks and survives refactors. Expected values come from the requirement, never
    from the code. Test the data layer against something that really filters.
12. **Separate before you lock.** Parallel workers get their own worktree, branch,
    files and output. A sentence in a brief is not a lock.
13. **Make operations idempotent.** Deploys, migrations and loops converge to the
    right state however many times they run and wherever they stopped.
14. **Script the check.** For non-trivial work, build the small script that does or
    proves it, seeded with a known-bad case it must catch.
15. **Minimize reader load.** Fewer layers between a question and its answer, less
    mutable state. A new reader finds where X comes from in 30 seconds.
16. **Prototype UI choices.** For a new interaction, build 2 or 3 throwaway variants
    and compare them on screen. Favor the user's experience over convenience.
