# Race mode

Give the same unit to 2 or 3 agents, pick the best result as a base, and graft the best
parts of the others into it by hand. It costs N times the unit, so use it only for a
contested one-way door: a schema, a public API, a data model, a migration, a wire format,
or a core abstraction, where `architect` found two plausible shapes and cannot pick from
reading alone. Never for routine batches, and never for design taste (prototype
variants and show them instead).

## Steps
1. **Frame.** Every candidate gets the same brief, so the brief is the contract. State
   the artifact. Write a rubric of 3 to 6 concrete, gradable criteria before spawning
   (for example: deletes branches, smallest public surface, migration reversible, passes
   the frozen scenarios). Candidates see the task, not the rubric. Declare the selection
   rule up front: `best-of` (pick and graft), `first pass` (first that passes the gate),
   or `rank all`.
   Gate: PASS when brief, rubric and rule are written.
2. **Isolate and spawn.** One worktree or output folder per candidate. Spawn all in one
   message, in the background, with the policy model. Ask each for the artifact plus a
   short rationale naming the alternatives it rejected.
   Gate: PASS when every candidate has its own path.
3. **Pick a base.** Score each candidate criterion by criterion, not on overall feel.
   Read each end to end before picking (in a subagent if large; keep only the scores).
   Pick the one a future maintainer can extend most easily without breaking invariants;
   on a tie, the cleaner boundary or smaller API. A second-opinion judge (a fresh agent,
   optionally a different model if policy allows) is optional, not default.
   Gate: PASS when scores per criterion are recorded.
4. **Graft.** Walk each losing candidate once for what is worth porting, usually one or
   two things, and fold each in by hand so the result keeps one design. If candidates
   converged, ship the shared shape with no graft. If they diverged wildly, the frame
   was under-specified: reframe and rerun; never average.
   Gate: PASS when each graft names its source.
5. **Verify** the result like any other unit: `review`, then `verify-change`.
   Gate: PASS at the result's head SHA.

## Output
The result, plus a short note: base and why, scores, each graft and its source, what was
rejected and why, convergence or dropouts, the verification result.
