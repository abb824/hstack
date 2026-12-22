# Seam checklist

Read by every reviewer (tier 1 and up) and by every stage review. Most costly bugs sit
where separately built parts meet, each of which passed its own tests. For each item,
answer "touched / not touched" for this diff. A touched item needs a `file:line` and a
check (a test, a query, a run) or it is a finding, in the shared finding format
(`reviewer-brief.md`), with no severity.

Add the project's own named `seams` from `.hstack/policy.md` to this list.

1. **Legacy or half-migrated accounts.** Users or records created before a migration,
   missing a row the new code assumes (profile, settings, role, link).
2. **Old records.** Data created before this change: null new columns, old enum values,
   old formats. Does the code read them, and does a backfill exist?
3. **Raw keys or untranslated text.** Internal codes, enum names or i18n keys reaching a
   screen, an e-mail, an export or a PDF.
4. **Status lifecycle and timeline.** Every status transition the change touches: who
   can trigger it, what it writes, which dates it sets, what happens on retry or undo.
5. **Computed results downstream.** A value computed here and reused in reports, exports,
   totals, notifications or another service. One canonical module per rule; a second
   implementation is a finding.
6. **What each role must not see.** For each role, the data and actions it must not
   reach: list endpoints, filters, exports, deep links, IDs in URLs, invite and
   role-change flows.
7. **Frozen or locked records.** Opening or reading a record that is final must write
   nothing. Reads never write; backfills are one-shot scripts, not read-path code.
8. **Non-transactional multi-step writes.** Two or more writes that can leave state
   half-applied on error or retry.
9. **Hidden missing inputs.** A fallback, default or neutral "pending" status that hides
   an input nobody owns. Every input from outside the repo needs an owner in the
   dependency register.
10. **Config and environment.** New env vars, flags, crons, secrets (by name), ports or
    scripts the deploy needs. Each must be in the runbook and present in every
    environment the change goes to.
11. **Over-mocking.** A test that mocks the thing it claims to test, or an internal
    module of this repo, proves nothing about it. Hand-rolled database or store fakes
    that ignore filters, ordering, constraints or tenant scope let a broken query pass.
    A new mock of an internal module or the database is a finding; mocks belong only at
    boundaries the repo does not own (third-party APIs, clock, e-mail).
