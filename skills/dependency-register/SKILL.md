---
name: dependency-register
description: 'Use while planning, before the first batch, and before any release. Lists every input produced outside the repo (upstream fields, env vars, secrets by name, jobs, DNS, third-party APIs, test accounts, answers) with an owner and a task; no silent fallback. Triggers: "external dependencies", "who provides what", "dépendances externes", "qui fournit quoi".'
---

# Dependency register

One table, `<state_dir>/dependency-register.md`, with a row for every input a spec needs
that someone outside the repo produces, each with an owner, a task and a status per
environment. It exists because missing outside inputs are usually found late, after
coding started, often upstream fields nobody asked for, and a neutral "pending" state
hides them until someone trips over one.

## When not to use
- Inputs the batch itself produces (code, migrations, seed scripts in the repo) →
  `plan-batches` owns them.
- Comparing env variable names across environments at release time →
  `release-readiness` runs that, and uses this register to close it.

## Steps
1. **Open the register.** Copy `templates/dependency-register.md` to
   `<state_dir>/dependency-register.md` if it is missing. Give each row an ID (`R-01`…).
   Gate: PASS when the file exists.
2. **Trace each spec.** For every scope item or spec, list each input it reads and who
   produces it, using the kinds in `references/input-kinds.md`. Divide and conquer: one
   read-only subagent per spec or area, brief = the spec path + that reference; it
   returns register rows only, no prose. Secrets and credentials appear by name only,
   never by value. Gate: PASS when every spec is traced, either to rows or to an explicit
   "no outside input" line.
3. **Owner and task.** Every row gets an owner (a role or team, never "TBD") and a task:
   a ticket ID if `tracker` allows it, otherwise an item in the state files. A row with
   no owner becomes a decision card at once (`scope-and-decisions`), blocking if a
   planned batch needs it. Gate: PASS when no row lacks an owner and a task; FAIL lists
   the rows, each with its card ID.
4. **No silent fallback.** Search the specs and the code for states that would hide a
   missing input: "pending" or neutral statuses, default values, empty results on error,
   "coming soon" screens, a caught exception that returns nothing. Each one must name the
   register row it waits for and be visible to someone (a log line, an admin flag, an
   agreed message). Add "does any fallback hide an unowned input?" to the review brief.
   Gate: PASS when every fallback maps to an owned row; FAIL lists the ones that do not.
5. **Gate the first batch.** Before `plan-batches` releases any worker: every row has an
   owner and a task, and every batch that needs an undelivered row lists it in
   `depends_on` (as `R-xx`). Gate: PASS → batches may start. BLOCKED names the rows and
   the batches waiting on them; other batches go on.
6. **Keep it current.** On a new spec or a scope change, trace only that spec again.
   Move each row through `open → requested → delivered → verified` and fill the
   "Verified in" column per environment. Gate: PASS when a batch starts only on rows
   that are at least `delivered` (or it carries a stand-in agreed by a card).
7. **Close before release.** Before pre-production, every row is `verified` in the
   target environment, proved by running something, not by asking: the variable name is
   present (`scripts/env-diff.sh`), the endpoint answers with the expected fields, the
   scheduled job is registered with the variables its command uses, the sender domain
   passes its check. Gate: PASS when no row is open for that environment; FAIL lists
   them. Production readiness stays the lead's call.

## Output
- `<state_dir>/dependency-register.md`: one row per outside input, with owner, task,
  status and environments.
- Cards for unowned rows in `<decisions>/`.
- In the reply: rows added, rows without owner (with card IDs), fallbacks found, and
  which batches wait on which rows.

## Cost
Cheap for one spec, inline. Medium when many specs are traced: one subagent per spec,
each returning rows only. Step 7 adds a few commands per environment.
