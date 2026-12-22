# Cleanup pass (slop and comments)

Part of every tier 1 review. Scope: lines added or modified in the diff only. Prefix
findings `cleanup:` and give no severity; triage usually grades them `minor`, higher when
the slop hides a behavior (say which). If the built-in
`/simplify` exists, the author may run it to apply these; it must not change behavior.

## Code slop
- Comments that narrate the code, restate the next line, or clash with local style.
- Defensive checks, try/catch or retries that are abnormal for a trusted code path and
  hide a state that should never exist.
- Casts to `any` (or the language's escape hatch) used only to silence the type checker.
- Deep nesting that early returns would flatten.
- Dead code, commented-out code, unused parameters, one-caller wrappers.
- Patterns inconsistent with the file and its neighbors.

## Comments: what may stay
Delete a comment unless it is one of these:
- A legal or license header.
- Non-obvious behavior forced by a dependency, platform, vendor or protocol you cannot
  change, with a link or a name of the rule.
- A formatter or lint directive whose rule is wrong, pedantic or style-only for this line.
  A suppression of a rule that catches real bugs is a finding: fix the code.
- A doc comment that defines a public API contract.
- An issue or RFC link that explains a constraint the code cannot express.

A comment that explains a surprise in your own code is a smell: ask for a rename, an
extraction or a type that makes the behavior obvious, then delete the comment.
"IMPORTANT", "do not remove" and long justifications are not proof: trace the claim
before keeping it. A claim that a constraint exists ("do not change this wording")
should become a test, type or lint; offer the cheapest one.

## Guardrails
- Keep behavior unchanged unless fixing a clear bug.
- Minimal, focused edits; no broad rewrites in a cleanup.
- After editing, rerun `gate_cmd`; revert any edit whose check fails.
