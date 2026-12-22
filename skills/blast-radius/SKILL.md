---
name: blast-radius
description: 'Use on an at-risk batch (policy `risky` or `seams`), a diff you don''t trust, or a brief asserting a fact about existing code. Finds what breaks outside the diff and proves the one safety fact by running real code. Triggers: "blast radius", "what could this break", "qu''est-ce que ça peut casser", "impact de ce changement".'
---

# Blast radius

Finds what a change breaks somewhere else, before it ships, and proves the one fact the
change is safe because of. Listing callers is not the job; grep does that in a second.
The job is the breakage grep will not show. Run it before design, not only before
shipping, when a brief asserts something about existing code: the assertion is a
hypothesis, and the consumer census decides the design.

A write-up that sounds right is worthless: it reads as convincing whether or not it is
true. So find the one or two facts the change depends on and prove them by running code.

**How sure are you.** For each fact the change's safety depends on, get it as far down
this list as is cheap, and say where it stopped.
1. You said so. Worthless on its own.
2. You pointed at the line: a real `file:line`, or the library's own source.
3. You showed the bad case cannot happen: you walked the failure step by step and it
   does not reach.
4. You ran it: a script or test that calls the real code and fails loud if you are wrong.
5. You reproduced it in the running app.

Level 4 is usually one small script that imports the same library version the app ships
and calls the exact function you are worried about.

## When not to use
- Every batch by default: tier 1 `review` is enough unless the batch matches `risky` or
  touches a named seam.
- "How does X work": use `understand`.
- The change is already failing somewhere: use `debug`.

## Steps
Run it as one subagent with a short brief (diff range or the asserted fact, plus pointers);
it returns the write-up below, not file dumps.

1. **Read the change.** The diff, the symbols it adds, changes and deletes, and what it
   now does differently, including what the diff does not spell out. Pull the PR and its
   commits at the exact head SHA.
   Gate: PASS when the behavior change fits a few sentences, hidden parts included.
2. **Find the one fact it is safe because of.** Most changes that look risky are safe
   because of a single fact, such as "this call only drops cache entries that are
   already dead". Find it. If it holds, most risky cases clear at once. Spend your time
   here, not on a long list of maybes.
   Gate: PASS when the fact is written as one sentence.
3. **Look where grep stops.** Read the source of the library you call and check its
   pinned version and any local patch. Work out when things run: async ordering,
   teardown, render and cleanup order of the framework. Follow what a symbol search
   misses: the JSON an API returns, a DB column, a wire format, another language reading
   the same bytes, a feature flag, a cron or job, a report or export, code three hops
   downstream, and the project's named `seams`.
   Gate: PASS when each consumer found is listed with `file:line` or "searched, none" and
   the search used.
4. **Be honest about each risk.** Give it a real chance of happening and a real cost if
   it does. Keep confirmed risks; list checked-and-cleared ones apart. Cite real
   `file:line`. A search that finds nothing is still an answer. Never invent a caller or
   an API.
   Gate: PASS when every risk has likelihood, cost and a way to check it.
5. **Prove the one fact.** Write a script or test that runs the real code, run it, and
   paste what happened.
   Gate: PASS when the fact reached level 4 or 5. Otherwise mark it `unproven`; an
   unproven fact on a `risky` batch is a blocking finding for `review`.
6. **Optional, for a wide one-way change:** run two or three independent attempts at
   steps 2 to 5 through `fan-out` race mode and merge the confirmed risks. Not by default.
   Gate: PASS when attempts agree on the safety fact, or the disagreement is reported.

## Output
Returned to the caller (the reviewer or the orchestrator), in `lang`, written per
`write-clearly`:
- **What it does.** What changed, including the part that is not obvious.
- **The one fact it is safe because of.** The fact, the level reached, and the proof
  (command and output). Or `unproven`.
- **Risks.** How each breaks, `file:line`, likelihood, cost, how to check, proof for the
  ones that matter.
- **Cleared.** What was checked and why it is fine.
- **Before you merge.** The cheapest test or repro that catches the real bug, including
  the script written in step 5.

Strip secrets and real customer values before anything goes into a PR or a public place.

## Cost
Medium: one subagent, one probe script. Heavier when the change crosses a wire format,
another service or a schema, and when step 6 runs.
