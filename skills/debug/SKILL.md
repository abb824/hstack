---
name: debug
description: 'Use when a defect''s cause is unknown or a fix already failed. Reproduce on the real surface, find the cause with runtime evidence, write a failing check when cheap, fix every site sharing the root cause, and test the premise after two failed fixes. Triggers: "debug this", "why is this broken", "fix this bug", "ça marche pas", "trouve la cause", "corrige ce bug".'
---

# Debug

Turns a reported defect into a root-cause fix with evidence: a repro that fails before
and passes after on the same surface, a mechanism confirmed at runtime, and every site
that shares the cause fixed in one change. It exists because guessed fixes, one-site
fixes and "could not reproduce" verdicts send the same bug back from QA again and again.
Every line you ship traces to runtime evidence. Code that "might help" is a hypothesis,
not a fix, and does not ship.

## When not to use
- The cause is known and the fix is small and provable: fix it, then `verify-change`.
- A question with no change expected ("why does X do Y"): use `understand`.
- A tester's failure that is not classified yet: run `qa-triage` first. Only failures
  tagged `code` come here.

## Steps
You stay the lead: plan, judge evidence, verify. Hand bulky work (log reading, traces,
one probe per hypothesis, the fix itself) to subagents through `fan-out`. They return
the reduced finding, never the raw dump.

1. **Reproduce on the real surface.** Drive the surface where the defect was seen (app,
   API, CLI, job, dev environment) at a named SHA, with the project's verify skill or
   driver. If it does not fire, tighten conditions, synthesize the trigger, or add
   instrumentation until it does. Ask the human only with a specific reason the surface
   cannot be reached, after driving it as far as it goes.
   Gate: PASS when the failure was observed and the exact steps and output are recorded.
   "Inconclusive", "could not reproduce" or another surface is BLOCKED, never PASS.
2. **Binary-search the cause.** List the candidate hypotheses. Each pass, take the split
   that rules out the most, collect runtime evidence (logs, instrumentation, a probe
   script, `git bisect`), and eliminate. When state is unclear, instrument and read it as
   the code runs; do not guess from source. For hangs, leaks, spins or visual glitches,
   capture a live artifact first (`references/runtime-forensics.md`).
   Gate: PASS when one mechanism survives and runtime evidence confirms it.
3. **Find the root and the family.** Ask why until you reach a wrong decision in the
   code. Is the triggering state legitimate? If yes, handle it where it broke. If it
   should never exist, find what produced it: a guard, retry, swallowed error or default
   at the symptom hides the bug. Then search for every site with the same fault (copies
   of the same rule, the same missing record, the same assumption).
   Gate: PASS when the root cause fits one sentence and the search command, its hit
   count and the site list are recorded.
4. **Failing check first, when cheap.** If a narrow test path exists, write the smallest
   test that encodes the intended behavior and run it before the fix. Quote the failure
   content: it must show the predicted mismatch, not an unrelated error. When a test
   would be slow, flaky or mostly mocks, use the closest executable check instead
   (`references/failing-check.md`).
   Gate: PASS when it is red for the predicted reason, or the alternative check and the
   reason are recorded.
5. **Fix the family.** Make the smallest change the evidence justifies, at the root, on
   every site from step 3. Run `architect` first if the fix changes an interface, schema,
   migration, concurrency, auth or a deploy contract (exception:
   `references/focused-fix.md`). Revert anything a refuted hypothesis motivated. Commit
   the failing check before the fix.
   Gate: PASS when the check and `gate_cmd` are green and each listed site is fixed or
   marked "not affected" with the reason.
6. **Verify on the same surface.** Replay the step 1 repro at the fix SHA. Unit tests
   show branch behavior, not that the bug is gone.
   Gate: PASS when the original repro passes on the same surface. Anything else is FAIL.
7. **Cap the rounds.** A fix that fails its gate starts round 2. If round 2 also fails,
   stop fixing. Write down the one premise both fixes assumed. Test it with an
   observation that would come out differently if it were false, and look at how the
   failures are distributed, not only how large they are. Then escalate: a decision card
   (`templates/decision-card.json`) with the premise, the test result and your
   recommended next step. No third fix before that.
   Gate: BLOCKED until the card is answered or the premise test opens a new mechanism
   (back to step 2, round count kept).
8. **Hand off.** Review is mandatory when the code enforces a data, money, permission or
   security invariant (`review`, tier 2). Open the PR with `templates/fix-pr-body.md`
   (`open-pr`). If finding the cause took a deep dig, propose the cheap always-on signal
   (log line, assertion, lint) that would have shown it at first look (`lessons-to-checks`).
   Gate: PASS when the PR body has "Sites checked" with the search command.

## Output
- A fix PR whose body follows `templates/fix-pr-body.md`: what was seen, cause (tag
  `code`), the family search command and sites, failing-before and passing-after output
  trimmed to the assertion and counts, the surface and SHA verified.
- A summary for the human in `lang`: what was broken, why, what changed, how it was
  proved. Strip secrets and real customer values from quoted evidence.
- On escalation: one decision card in `decisions`.

## Cost
Medium. Heavier when the repro needs a deployed environment, when runtime forensics
are needed, or when a premise round runs. Parallel hypothesis probes cost more tokens
but less wall time; use them when hypotheses are independent.
