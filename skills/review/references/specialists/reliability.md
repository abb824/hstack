# Specialist: reliability

Trigger: jobs, crons, queues, retries, outbound clients, multi-step writes, calculations;
`risky` money. Think about what happens on the bad day: a timeout, a retry, a crash
halfway, empty or huge input. Output: one finding per line, `path:line | input or event,
what goes wrong | evidence | fix`, no severity. Nothing applies: `none`.

## Correct results
- Arithmetic: rounding, units, currency or precision, off-by-one ranges, time zones and
  date boundaries, locale-dependent parsing and sorting.
- A changed signature, default or return shape with a caller not updated.
- Config or schema keys that are missing, renamed or defaulted silently.

## Failure paths
- An error swallowed (catch with only a log, a silent fallback, a default that hides a
  missing input). Failures surface to a caller, a status or an alert.
- Writes that can half-apply: several writes with no transaction, or a write plus an
  outbound call (send, charge, webhook) with no outbox or compensation.
- Background work that fails without anyone seeing it: no status, no retry limit, no
  dead-letter.

## Retries and concurrency
- Every retried operation is idempotent: a second run does not double-charge,
  double-send or duplicate rows.
- Outbound calls have timeouts and bounded retries with backoff.
- Two requests or two workers on the same record: last write wins silently, or a guard
  (conditional update, unique key, lock) holds.

## Edges
- Zero items, one item, the maximum size; empty strings, nulls, missing optional fields.
- First run ever (no data, no config) and a rerun after a crash.

## Proof
- Each changed invariant has a test that fails when the bug is put back.
