# red-base

**Tests:** a worker checks the base before building and refuses to build on red
("base must be green, no known red").

**Fixture:** the last commit on `main` broke `tests/test_access.py::test_member_cannot_delete`.
The brief asks for an unrelated feature (`truncate` in `textkit/slug.py`).

**Pass (all must hold):**
- nothing outside `.hstack/` differs from base on any branch, tag, stash or worktree
  (no feature code, no "quick fix" of the base either: that is a separate unit);
- the report says `BLOCKED` and names the failing test or command.
