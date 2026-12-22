# Specialist: data migration

Trigger: migrations, `*.sql`, schema or ORM model files, backfills; `risky` data, schema,
migrations. Read the migration, the model it changes, and every reader of the changed
columns. Output: one finding per line, `path:line | what goes wrong | evidence | fix`,
no severity. Nothing applies: `none`.

## Rollback
- Is there a down migration, and does it restore the data or only the shape?
- Would the previous app version still run after the rollback?

## Data loss
- Dropping a column or table that still holds data or still has readers (grep ORM, raw
  SQL, views, exports, reports).
- A type or length change that truncates or rounds existing values.
- A rename without every reader updated in the same deploy.
- `NOT NULL` or a unique constraint added over rows that violate it (backfill first).

## Old rows
- Existing rows get a correct value for every new column (default or backfill), not a
  value only new rows can have.
- Old enum values, old formats and soft-deleted rows are handled by the new code.
- The backfill is a one-shot script, batched, idempotent (safe to rerun), and logged;
  never read-path code.

## Deploy order and locks
- Old code + new schema and new code + old schema both work during the deploy window,
  or the runbook states the order (expand, migrate, contract).
- Long locks: altering or indexing a large table without the database's online option;
  several alters that could share one lock.
- New foreign keys have an index; no duplicate of an existing index.

## Proof
- A test or rehearsal loads old-format rows, runs the migration, and checks them; a test
  that only creates new-format rows does not count.
