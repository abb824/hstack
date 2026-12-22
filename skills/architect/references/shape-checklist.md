# Shape checklist and sketch format

## Model the domain in the structure
- A state machine (an enum of states plus allowed transitions) instead of several
  booleans that must stay in sync.
- A typed model instead of loose parameters; a discriminated union, a map or a registry
  instead of the same if/else chain spread across files.
- A table of rules instead of nested conditions when the rules are data.
- Make invalid states impossible to represent rather than checked everywhere.
- Do not force it: boring local code is fine when the shape is clear and will not grow.
  Distrust an abstraction that adds a layer without deleting branches or invalid states.
- The sign this was skipped: a feature that adds one more branch to an existing chain,
  or a second flag that must agree with the first.

## Ownership and seams
- Every piece of state has one owner module that writes it. Others read through it.
- Every seam (status lifecycle, a "current value" or precedence rule, access checks, a computed
  result feeding a report) has one canonical module, and a structural test or lint
  that fails when someone writes or re-computes it elsewhere.
- Reads never write. Backfills and catch-up fixes are one-shot scripts, not code on
  the read path.
- Scripts and tooling import production logic; they never copy it.
- Multi-step writes that must succeed together are in one transaction or are
  idempotent and resumable.

## Boundaries
- Parse and validate outside data once, at the boundary; trust the types inside.
- Errors are handled where they can be acted on, not swallowed into an empty result
  (that hides missing inputs; see `dependency-register`).
- Concurrency: for each shared value, what happens if another worker, request or job
  writes it at the same moment? If not "nothing", isolate before you lock.

## New requirement into an old design
Design it in as if it had been there from day one. If the old shape cannot hold it
without a special case, change the shape; migrate every caller and delete the old path
in the same wave, no shim kept forever.

## Sketch file: `<state_dir>/sketches/<topic>.md`
```
# Sketch: <topic>
Status: chosen | waiting on D-0xx
Touches: <module: pointer>, <table>, <interface>, <role>, <job>

## Chosen shape
<types and signatures, no bodies>
Owners: <state> → <module>
Seams: <seam> → canonical module <path>, guarded by <structural test or lint>

## Rejected shape
Three lines: what it was, why not.

## Open questions
- …

## Deviations
| What changed | Why | Accepted by | Date |
|---|---|---|---|
```
