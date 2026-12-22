# Lens: intent alignment

Did the diff build the reading of the request that its author meant? Feedback-driven work
fails most often by building a defensible reading that is not the one the requester had.
Run with no context other than the verbatim words and the diff.

## Inputs
- The lead's or client's verbatim words, quoted, with their source (`intake.md`, ticket,
  meeting note). Restated or summarized requests do not count: if only a restatement
  exists, say so and stop.
- The diff range and its tests.

## Steps
1. **List the readings.** Every defensible reading of the words, numbered. Vary who it is
   for (which role), where it shows (which screen, export, message, API), when it applies
   (new records only, or existing ones too), and what "done" looks like to the requester.
2. **Say which reading the diff implements**, citing the lines that decide it. If it
   implements none fully, say which comes closest.
3. **Name the divergence.** Where the words put the expectation (the surface, the role,
   the data) versus where the diff and its tests act. A test that exercises a different
   surface than the one the words name is a divergence.
4. **Stay descriptive.** Do not propose new work, and do not judge which reading is
   right: that is the lead's call through `scope-and-decisions`.

## Output
```
readings:
  R1 <one line>   R2 <one line>   ...
implements: R<n> (<path>:<line>, <path>:<line>)
```
Then one finding per divergence, in the shared finding format, prefixed `intent:`:

`intent: <path>:<line> | words say "<quote>" (R<n>); diff does <what> | evidence: <lines, tests> | fix: ask the lead to pick R<n> or R<m>`

When the diff matches the only defensible reading, return `aligned: R1` and nothing else.
Triage sends a divergence that changes scope to a decision card, never to a fixer.
