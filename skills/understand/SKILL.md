---
name: understand
description: 'Use for "how does X work", "why is it like this", "where should this live" or "explain this", and before changing unfamiliar code. Answers from code and history, cites every claim, marks inference, delegates bulk reading to read-only subagents. Triggers: "how does this work", "comment ça marche", "pourquoi c''est fait comme ça", "explique-moi".'
---

# Understand

Answers a question about existing code with evidence: the code for how it works, the
record (commits, PR discussions, issues, decision cards, design notes) for why it is
that way. Every non-obvious claim cites `file:line` or a commit or PR; anything the
evidence does not show is marked as inference. The reading is done by read-only
subagents that return short cited conclusions, so the orchestrator understands a
subsystem without filling its own context with it.

## When not to use
- A defect whose cause is unknown → `debug` (runtime evidence beats reading).
- Designing a change → `architect` (which calls this skill for its tracing).
- "What changed since I left" → `catch-up`.

## Steps
1. **Frame.** Restate the question in one line. Pick the mode: `how` (runtime flow,
   structure, ownership, "where should this live"), `why` (rationale, a regression, a
   threshold, a past choice), or `explain` (a person wants to understand: how and why,
   then a plain account). Name what the answer is for (about to change it, reviewing,
   debugging, onboarding): that sets the depth. If the question is ambiguous, state
   your reading and go on. Gate: PASS when question, mode and purpose are written.
2. **Small? Read it yourself.** One function or one file you can read in a few hundred
   lines: read it inline and skip to step 4. Gate: PASS when the answer fits that
   budget; otherwise go to step 3.
3. **Delegate the reading.** Spawn read-only subagents with the briefs in
   `references/briefs.md`, in parallel: for `how`, one explorer per area (split a large
   subsystem by area, never one agent reading everything); for `why`, one historian
   reading the history of the exact lines and files involved. Each returns at most
   about 30 lines: the answer, citations, and what it could not find. No file dumps.
   Gate: PASS when each return cites its claims. A return without citations is FAIL:
   re-brief once with the gap named.
4. **Check the hinge.** Open yourself the one to three cited places the answer rests
   on. When code and record disagree, the code is how it works now and the record is
   why it was meant to; say so. Gate: PASS when the hinge claims are confirmed; a claim
   that fails the check is dropped or marked unverified.
5. **Answer.** In `lang`, plain words. Lead with the answer in one or two sentences,
   then the mechanism, then the why with the historian's confidence words kept intact
   ("the PR says", "inferred from"), then what the evidence does not answer. In
   `explain` mode follow `references/explaining.md`: smallest complete answer first,
   deeper only when asked. Gate: PASS when every non-obvious claim has a citation or an
   "inferred" mark.
6. **Keep it if it will be reused.** When workers will need the answer (a brief is
   coming), save it as `<state_dir>/notes/<topic>.md` and point briefs to it instead of
   pasting it. Gate: PASS when saved, or not needed.

## Output
- The answer in the reply, with citations and inference marked.
- Optionally `<state_dir>/notes/<topic>.md` for reuse by briefs.
- No code change. If a change is needed, say which playbook comes next.

## Cost
Cheap for one function or file (inline). Medium with one to three read-only subagents.
Heavier for a whole subsystem with a thin record: split by area, never widen one agent.
