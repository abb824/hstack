# Writing scenarios a tester can run without guessing

## Shape
```
S-03 [blocking] When <role> <does X> on <record in state Y>, then <observable result>.
  Preconditions: <role> test account · fixture FX-12 · record in state "submitted" · env: dev
  Scope: P-04
  Covered by: (filled in the .verif.md, not here)
```

## Rules
- **One behaviour per scenario.** Two "then"s that can fail separately are two scenarios.
- **Observable result.** Something a user sees or a stored value someone can read: a
  text on screen, a row in an export, a status, an e-mail in a test inbox. Never "the
  function returns" or "the code calls".
- **Exact text in double quotes.** `then the banner says "Request sent"`. The plan
  verifier greps quoted text in the code at the integrated SHA, so quote only text the
  product really shows (or its translation key, written as the key).
- **Expected values come from the requirement.** From the scope item, the decision
  cards and the spec. Never read them off the code: a plan copied from the code tests
  what was built, not what was asked.
- **Preconditions carry everything.** Account by role (never a password or a real
  address), fixture IDs, record state, environment, feature switches. If the tester
  needs it, it is a precondition. There is no "note to tester".
- **Fixtures by ID, never "a similar one".** The tester uses exactly the named
  fixtures. If no fixture has the case under test, the scenario is not ready.
- **Out of scope, written down.** List what this batch does not do, so a tester does not
  fail it for a missing later piece.
- **Regressions are blocking.** Any scenario protecting existing behaviour is `[blocking]`.
- **Short.** A batch usually has 3 to 10 scenarios. A plan of a hundred scenarios nobody
  runs is worse than eight that are run every time.

## Seam scenarios to consider (keep those the batch touches)
- A role that must not see or do something tries it.
- A record created before this change (old shape, missing new fields).
- A legacy or half-migrated account.
- Each status transition the batch adds or changes, and the timeline dates it shows.
- A computed value reaching a downstream report or export.
- A frozen or locked record is opened: nothing is written.
- Untranslated keys or raw codes appearing in the interface.

## Fixtures
- Fixtures come from a generator in the repo that checks its own output and writes the
  expected values next to them (for example `expected_values.json`, keyed by fixture ID).
- Fix a fixture bug in the generator and keep the old version so the bug can be replayed.
- Real samples stay local and ignored by git. Shared environments only get generated data.

## The lead's card (in `lang`, 5 to 8 sentences)
1. What this batch lets a user do, in one sentence.
2. What will be checked (the blocking scenarios, in plain words).
3. Which test accounts and data are used.
4. What is not in this batch.
5. What could still go wrong and how we would see it.
No IDs, no code names, no jargon. The lead should approve it in under two minutes.
