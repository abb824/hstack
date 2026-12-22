---
name: catch-up
description: 'Use when the human returns, at a decision point, at the end of a run, or to say something plainly. What changed in plain words, then every item waiting on them with your pick, evidence and risk, decidable from the reply alone, phone-readable. Triggers: "catch me up", "where are we", "say it plainly", "on en est où ?", "fais-moi le point", "explique simplement".'
---

# Catch-up

Gives the human, in their language, what changed since they last looked and every call
only they can make, each with a pre-selected pick so the answer can be one tap. It exists
because the lead manages by exception: they spend little time, never read code, and must
still be able to decide from the reply alone. Most of the reply is spent on the calls, not
on the story.

## When not to use
- Writing a new decision card from scratch: use `scope-and-decisions` (this skill
  presents cards; it does not invent them).
- A status line for another agent: use the message format in
  `qa-triage/references/handoff-state.md`.
- "Say it plainly" about your last message only: skip to step 4 and restate that message
  in plain words, shorter, with no jargon.

## Steps

1. **Fix the window.** Read `.hstack/policy.md` for `lang` and `outward_actions`. The
   window starts at the human's last message, or at the time stored in
   `<state_dir>/last-catch-up`, or at the period they name ("this week": resolve it to real
   dates). Notifications and subagent results are not their messages.
   Gate: PASS when the window is stated as real dates or a message reference.

2. **Gather, read-only.** Collect your own work, subagent reports, batch cards, open
   decision cards in `decisions`, and the live state of each PR, check run, deploy and
   verdict this window touched (`gh pr view`, `gh pr checks`, the deploy-check output).
   Check live; never trust memory. For a period summary, read authored commits with
   `git log --no-merges --since --until` and describe changes by what they do. With many
   sources, give each to a subagent that returns facts with links, not file dumps. Change
   nothing in this step: no code, no jobs, no posts.
   Gate: PASS when every fact and number you will show was checked against its source;
   say so when you corrected one.

3. **Pick the action items.** An action item is a call only the human can make:
   a blocking decision card, an approval, a promotion to staging or production, a demo, an
   irreversible action, access you lack. Work you can still do yourself is not an item.
   Never invent one. Include items raised earlier that still wait. For each: the call,
   your pick, what it changes for users, the evidence behind the pick, the risk (even when
   low), and a link. Write "unknown" for a missing fact.
   Gate: PASS when every item has all six parts or an explicit "unknown".

4. **Write the reply in `lang`** (shapes in `references/reply-shapes.md`):
   - One opening sentence naming what waits on them, or saying nothing does.
   - What changed: under 100 words, one bullet per thing they asked for, written the way
     you would say it out loud, with done / running / failed / not checked. Say "the
     tests pass", not "CI is green". No hashes, file paths, commands or counts unless
     needed to act. Name things the way the human names them.
   - The items, riskiest first, about 30 words each, numbered, with options lettered so
     the reply can be "1A 2B". Items sharing one call: the call and pick once, then one
     bullet per item.
   - One line on what you will do next without them.
   Phone-readable: short lines, no wide tables, no code blocks.
   Gate: PASS when each item can be decided without opening anything; never shrink or
   drop an item to save words.

5. **Decide whether to push.** Write the reply to the chat and, if the project has one,
   the dashboard or state file. Push a notification only at a decision point: a blocking
   decision, a batch blocked after 2 rounds or escalated after 3 QA failures, a stage done
   and green, something ready to demo. Never push progress. Any message to a person
   outside the run follows `outward_actions` (default: ask first). Update
   `<state_dir>/last-catch-up`.
   Gate: PASS when a push matches one decision-point trigger, or no push was sent.

## Output
- The reply, in `lang`, in chat (and the dashboard or state file if the project has one).
- At most one push, only at a decision point.
- `<state_dir>/last-catch-up` updated with the time of this catch-up.

## Cost
Cheap. Medium when many PRs, agents or environments must be checked live; delegate the
gathering then.
