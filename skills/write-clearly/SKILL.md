---
name: write-clearly
description: 'Use when writing or editing anything a person reads: PR bodies, decision cards, summaries, release notes, runbooks, READMEs, commit messages, replies. Plain words, one idea per sentence, real symbol names, no filler, in the reader''s language. Triggers: "write this up", "make it clearer", "rewrite this", "rédige", "reformule", "rends ça plus clair".'
---

# Write clearly

Produces text a tired reader understands on the first read, in the reader's language. It
exists because agent prose drifts into filler, vague claims and invented jargon, and
because the person who decides often reads on a phone between two meetings. Clear text
gets answered; unclear text gets skipped or asked about again.

## When not to use
- Code identifiers, UI copy and error strings: follow the project's naming and copy rules.
- Structured artifacts with their own template (decision card, fix PR body, runbook):
  fill the template first, then apply the sentence rules here to the free text.

## Steps
1. **Pick the reader, the language and the kind of text.** Human-facing text (summaries,
   cards, release notes, questions, replies) is in policy `lang`. Code, commits and PR
   bodies follow `code_lang`. Keep symbol names, commands, file paths and error messages
   exactly as they are; never translate them. Pick one kind per text: how-to (steps to
   a goal), reference (facts to look up), explanation (why), or status (what changed,
   what is waiting).
   Gate: PASS when reader, language and kind are known.
2. **Lead with the point.** First line: the answer, the outcome, or the ask. Then the
   evidence, then the detail. For a status: what changed for the reader, then what
   waits on them, each with your recommendation.
   Gate: PASS when the first line alone tells the reader what they need to know or do.
3. **Write the sentences.**
   - One idea per sentence. Split a sentence the reader would read twice.
   - The plain, everyday word. Say what a named pattern means the first time.
   - The real name of the thing: the function, file, flag, command, table, screen.
     One name per thing, repeated; no synonyms for variety.
   - Numbers instead of adjectives: "3 of 12 tests fail", not "several tests fail".
   - Active voice: say who does what. Commands for instructions, condition first.
   - Concrete over abstract: "the build fails when a column is renamed", not "schema
     changes can cause issues".
   - Short lists for parallel items; numbered only for sequences.
   Gate: PASS when no sentence carries two ideas.
4. **Cut.** Remove filler, hedges, praise, chatbot closings, generic conclusions and
   AI tells (`references/patterns.md`, English and French lists). Delete every sentence
   that could appear unchanged in another project's docs.
   Gate: PASS when a pass over `references/patterns.md` finds nothing.
5. **Check it as the reader.** Read it once, top to bottom, as the person receiving it,
   with no other context. Every "it", "this" and "they" points to one obvious thing. No
   secrets, credentials or real customer values; name accounts by role. Every count or
   claim is true at the SHA it describes.
   Gate: PASS when nothing needs a second read. FAIL sends you back to step 3.

## Output
The edited text, in place (file, PR body, card) or in the reply. No report about the
edit unless asked.

## Cost
Cheap. Inline, no subagent. For a long document, edit section by section.
