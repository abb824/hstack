# Runtime forensics

Read at debug step 2 when the defect is a hang, a spin, a leak, a slow path or a visual
glitch: anything where reading source gives theories, not evidence.

1. **Capture a live artifact** on the matching surface: a CPU profile for a spinning
   process, a heap snapshot for a leak, a browser performance trace for a visual glitch,
   a slow-query log or `EXPLAIN` for a slow request, a thread dump for a hang.
2. **Reduce it in a subagent.** Large artifacts never enter the orchestrator's context.
   The subagent returns the smoking gun only: the function on the hot path, the retainer
   chain from the leaked object to a root, the loop that fires without input, the query
   and its plan.
3. **Prove the mechanism cheaply.** Inject a probe into the running process, add one log
   line, or hot-patch locally, and check that the predicted change in the signal happens.
4. **Map it to source:** file, symbol, the line that allocates, schedules or queries.
5. **Report:** the signal captured, the reduced finding, how the mechanism was proved,
   the source location, and artifact paths. No fix in this step; go back to debug step 3.

Before printing configuration or service responses, select known non-sensitive fields.
Never dump a whole environment or config.
