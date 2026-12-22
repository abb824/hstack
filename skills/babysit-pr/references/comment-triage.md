# Comment triage (review bots and reviewers)

The goal is not to ignore review bots, and not to treat every comment as a required change.
Verify each claim against the current code at the PR head before acting.

## Rubric
- `fix`: a plausible correctness, security, privacy, data loss, auth, money, migration,
  idempotency, race or shipped-behavior issue; or a mechanical point with a single answer
  you agree with (rename, guard clause, formatting). Fix it in the lowest PR that owns the
  code, quote the comment in the commit message, reply with the commit SHA, resolve.
- `dismiss`: the current code or context proves no change is needed (the guard exists on
  the head, the symbol is used later in the stack, a shared component already enforces
  it). Reply with the concrete disproof (file:line, test name, command output), resolve.
- `ask`: novel, ambiguous, high severity, or about security, privacy, auth, money, data,
  permissions, migrations or concurrency; or the fix would change product intent. Do not
  guess. Send it to the orchestrator: a decision card when it touches data, money,
  permissions or scope; a non-blocking design note when it is a design or wording choice.

When in doubt, ask. Skipping a noisy style comment is cheap; skipping a real data or
security bug is not.

## Cheap verifications before you classify
- A claim that a test no longer matches the code or the docs: run that test on the head.
  Red confirms the claim; green is the disproof for the reply.
- A "missing check" finding from an earlier review run: look at the head, not the commit
  the bot saw. A later commit may already add the guard. Still check the guard runs before
  the side effect and covers the principal in question.
- "Unused export": search the later PRs of the stack before dismissing.

## Never dismiss by pattern
Security, privacy, auth, money, data retention, permission boundaries, migrations, schema,
concurrency and cross-system findings, and any high-severity finding. A past dismissal of
something similar is an owner's judgment on that PR, not a rule.

## Learned patterns (project-local)
Keep project patterns in `<state_dir>/triage-patterns.md`, in this shape:

```markdown
### <short pattern name>
- Confidence: candidate | recurring | strong
- Skip when: <conditions that must all be true>
- Do not skip when: <risk boundaries>
- Example signal: <phrases or code context>
- Source: <PR link or one-line note>
```

`candidate` after one or two cases, `recurring` after several real dismissals, `strong`
only when narrow, verified many times and low-risk. A pattern seen twice is a candidate for
`lessons-to-checks`: a lint or test beats a skip rule.
