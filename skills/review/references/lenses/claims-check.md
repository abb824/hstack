# Lens: claims check

Last pass of the tier 1 reviewer. Run it only after your own trace of the diff is done,
so the author's account cannot steer what you looked at.

## Read the claims now
Open, for the first time, the PR body ("What changed", "How to test"), the plan entry the
batch was built from, and the worker's report if the brief names one. They are testimony,
not evidence. A claim repeated in a code comment or a commit message is the same claim.

## Extract checkable claims
Keep the claims a reading of the code can falsify:
- what the change does ("rejects expired invites", "totals now exclude cancelled rows");
- what it preserves ("no change for existing accounts", "the old endpoint still works");
- order and timing ("writes the audit row before sending");
- arithmetic and rounding;
- parity ("same rule as the export", "exactly like the list view");
- scope ("only touches the editor role", "no migration needed");
- proof ("covered by the new test", "tested on all roles").
Skip intentions and opinions ("cleaner", "faster to read").

## Try to falsify each one
Use what you already traced. When it is not enough, read the code that decides: the
compared-to function, the real callee, the test the claim cites and what it asserts, the
data the claim assumes exists. A cited test that does not assert the claimed outcome
falsifies a proof claim.

## Output
One finding per falsified claim, in the shared finding format, prefixed `claim:`:

`claim: <path>:<line> | claimed: "<quote or tight paraphrase>"; the code does <what> | evidence: <what you read> | fix: the code or the claim`

Claims that hold produce nothing. A claim you could not decide is not a finding; list it
once at the end as `undecided: "<claim>" (would need <check>)`.
