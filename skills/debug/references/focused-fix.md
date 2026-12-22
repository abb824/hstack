# Focused-fix exception

Read at debug step 5 when you want to skip `architect` and the wider trace.

One scoped worker may fix a reproduced failure after a focused read of the code and its
local history, without `understand` or `architect`, only when all of these hold:

- Runtime evidence puts the cause in one subsystem.
- The fix keeps interfaces and state semantics: no signature, ownership, schema,
  migration, security, concurrency, transaction, or deploy/routing change. Security
  includes authentication, authorization, cryptography and secret handling.
- A cheap regression check exercises the failure, and the original surface is available
  for verification.
- No competing design or contradictory evidence remains.

Record the evidence for each condition before skipping. The worker implements; the lead
still plans, reads the diff and verifies. If any condition is false, unknown, or later
contradicted, go back to the full steps. Required review stays required.

A small patch alone never qualifies a fix for this exception.
