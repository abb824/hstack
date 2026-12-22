# Specialist: state machines

Trigger: a status or kind enum, its transitions, approval, invitation, moderation or
queue handlers; the `status lifecycle` seam. Kinds that share a branch look covered when
only one of them is tested; this checklist names every cell so the untested ones show.
Output: one finding per line, `path:line | cell or transition, what goes wrong |
evidence | fix`, no severity. Nothing applies: `none`.

## Build the matrix (read the code after the diff, not only the hunks)
1. **States**: every status the record can hold, including ones the diff did not add
   when it changed the shared path.
2. **Kinds**: every type or `case` the transition code handles; a `case` that falls
   through to a sibling is its own kind.
3. **Actions**: every event that moves a record: submit, approve, reject, cancel, expire,
   withdraw, retry, undo, and the automatic ones (jobs, timeouts).
4. **Expected result per kind × action**, from what the kind means to its owner, not from
   what the code does: the new status, the target record (kept, changed, deleted), the
   dates and audit rows written, who is notified.
5. **Test per cell**: `path:line` of a test that runs exactly that kind and action and
   asserts the resulting record. A sibling kind's test, a status-only assertion or a
   mocked store does not cover the cell. Never invent a path.

## Findings
- An untested cell: one finding per cell, with the expected result and a test outline.
- A wrong result: the code leaves a different record than step 4 (a "deactivate" that
  deletes); cite the line that takes the wrong path.
- Collapsed kinds: one branch sends several kinds down one destructive path.
- An illegal transition the code allows (from a final state, skipping a required step),
  or a legal one no role can trigger.
- Retry and concurrency: the same action twice, or two actions at once, leaves one valid
  state (guarded update, unique key, or lock).
- Reads that write: opening a final record changes nothing.

Return the matrix as a compact table before the findings.
