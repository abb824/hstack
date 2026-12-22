# <Project>

Keep this file under 40 lines. No project overview: agents read the code. Every line
must still be true; each line is a rule a hook or lint cannot enforce yet.

## Commands
- Gate (green before "done"): `<typecheck && test && lint>`
- Fast check while editing: `<changed tests only>`
- Run: `<dev server>` · E2E: `<e2e command>`

## Where things are
- Canonical module per seam: `<seam> → <path>` (never re-implement these)
- State for agents: CONTEXT.md, TODO.md, `.hstack/state/`; rules: `.hstack/policy.md`

## Rules not yet enforced by a check
- <rule>  (turn it into a lint, type, test or hook, then delete this line)
