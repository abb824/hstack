# Specialist: performance

Trigger: queries in loops, list endpoints, indexes, caches, frontend bundles or render
paths. File only costs that grow with data, users or time, with the size that makes them
hurt; no micro-tuning. Output: one finding per line, `path:line | what grows and at what
size it hurts | evidence | fix`, no severity. Nothing applies: `none`.

## Database
- A query inside a loop or per-item resolver (N+1); batch or eager-load instead.
- A new filter, sort or join column without an index; a new foreign key without one.
- A list or export with no limit or pagination; a count over a whole table per request.
- Fetching whole rows or nested objects when a few fields are read.

## Algorithms
- Nested loops or repeated linear searches over collections that grow; use a map or set.
- Sorting or filtering the same large collection several times.
- Work redone per request that could be computed once (cached, or at write time), and
  the cache's invalidation is correct.

## Async and I/O
- Blocking I/O or heavy CPU in an event loop or request handler.
- Sequential calls that do not depend on each other (fetch waterfalls).
- Unbounded fan-out: one request spawns N outbound calls or jobs with no limit.

## Frontend
- A new heavy dependency or a whole-library import where one function is used.
- Large assets added without compression or lazy loading.
- Re-renders on every keystroke or tick from unstable references; long lists not
  virtualized.

## Proof
- For a hot path, name the measurement that would settle it (query plan, timing at the
  realistic size) instead of guessing; a guess is not a finding.
