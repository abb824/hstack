# Acceptance scenarios: <batch>

Written by an agent that will NOT code the batch, approved by the lead, then
frozen (`touch FROZEN` in this folder). Changing a frozen plan needs a card.

Scope IDs: P-03, P-04
Out of scope: …

S-01 [blocking] When <role> <does X> on <record in state Y>, then <observable result, exact text if any>.
  Scope: P-03
  Preconditions: account by role (never credentials), fixture IDs, record state.
  Covered by: e2e/<file>::<test> | unit/<file>::<test>

S-02 [non-blocking] When …, then ….

## Card for the lead (5 to 8 sentences, plain language, lead's language)
What will be checked: …
What is not in this batch: …
