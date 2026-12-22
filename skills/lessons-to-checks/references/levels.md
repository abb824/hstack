# Levels, proofs and the rule table

## The levels, highest first

| Level | What it does | Typical move |
|---|---|---|
| Architecture | The mistake has no place to happen | One owner per piece of state; one supported way per task; hide internals so the wrong import fails; one source of truth instead of hand-synced lists; delete old ways and dead code an agent would copy |
| Type | The bad state cannot be written | Branded IDs, discriminated unions for statuses, a typed API that only accepts valid inputs, `readonly` on frozen records |
| Lint / CI check | Bad code is rejected with the fix named | `no-restricted-imports` / `no-restricted-syntax` with a message naming the module to use; a script that greps for the pattern and fails only on new lines |
| Test | The behaviour is pinned | A test of what users observe; a structural test that scans for writes outside the owning module; fix or delete tests that pass when the behaviour breaks |
| Hook | The agent cannot finish or act while wrong | Stop hook "not done while red"; PreToolUse guard on frozen files or secrets |
| Doc | Judgment only | A short rule with one example of the failure; only when nothing above can catch it |

Common classes and where they usually land:
- Re-implementing a core rule in several places → architecture (one module) + lint
  forbidding the copy.
- Writes spread over many files for one status → architecture (one writer) + structural
  test.
- Hand-rolled database fakes that ignore filters → shared test helper + lint against
  hand-rolled mocks.
- Scripts copying production logic → scripts import the source; lint on the copy.
- Reads that write → test "opening a frozen record writes nothing".
- PR missing "How to test" → CI check on the PR body.
- "Done" while red → Stop hook (`hooks/green-gate.sh`).

## Proving a check fails on the real past mistake

```bash
git worktree add ../proof-<class> <sha-before-the-fix-or-the-bad-commit>
cd ../proof-<class>
git cherry-pick --no-commit <commit-that-adds-the-check>   # or copy the rule file in
<the check command>        # must FAIL, and the message must name the fix
cd - && git worktree remove ../proof-<class>
<the check command>        # must PASS on current HEAD
```

If the bad commit cannot be found, rebuild the smallest diff that reproduces the mistake
from the evidence, and say so in the commit body. Paste the failing output's first lines
into the commit body as proof.

## Rule → enforcer table

Keep it in CLAUDE.md or a file it links to. One row per rule.

| Rule | Enforced by | Proved on | Since |
|---|---|---|---|
| Status writes go through the status module | `test/structure/status-writes.test.ts` | revert of `<sha>` | 2026-01-05 |
| Never mark done while the gate is red | `hooks/green-gate.sh` | session where it was skipped | 2026-01-02 |
| Pick the smaller migration range per batch | doc (judgment) | — | 2026-01-08 |

Watch list (seen once, not yet a class): `<pattern> · <evidence>`.

When the human corrects you: fix the mistake and add the rule. If the rule was already in
the table and enforced by "doc", that is a repeat: move it up a level in the same change.
