# Briefs for the reading subagents

Every brief is short, read-only, and points to files or refs instead of pasting them.
Use the session's model unless the policy `models` says otherwise.

## Explorer (how)
```
Goal: explain how <X> works so an engineer new to this area can change it safely.
Question: <the one-line question>
Area: <folders or entry points to start from>; stay inside it unless a call leads out.
Read-only. Do not edit, run migrations, or start services that write data.
Return (max ~30 lines):
- the answer in 2 sentences;
- the flow, step by step, each step with file:line;
- who owns which state, and where the boundaries are;
- what you could not find or could not confirm.
No file dumps, no long quotes.
```
For placement questions ("where should this live"), add: "Say which module owns the
neighbouring concepts and which layer the new code belongs to, with file:line evidence."

## Historian (why)
```
Goal: find why <X> is the way it is, from the record, not from the code.
Targets: <files and line ranges>, <symbols>.
Read-only. Use: git log --follow and git log -L on the targets, git blame on the key
lines, the PR discussions and linked issues of the commits that introduced and later
changed them, decision cards and design notes in the repo.
Return (max ~30 lines):
- what the authors wrote, quoted briefly, each with commit SHA or PR number;
- your own inferences, each marked "inferred";
- what the record does not answer.
```

## Splitting
- Split by area (one explorer per module or layer), not by question part.
- Two to three subagents in parallel is usually enough. More means the question is too
  wide: narrow it first.
- If an explorer finds the question is really "why", start a historian with the exact
  lines it found.
