---
when: Structure must change and behavior must not.
---
# Refactor
1. Pin behavior (characterization test, snapshot, equivalence script). Gate: pin exists and passes.
2. Target shape → `architect`. Gate: the shape removes branches, states or layers.
3. Subtract first, then reshape; migrate callers and delete the old API in one wave. Gate: pin green after each step.
4. Review for reader load, verify → `review`, `verify-change`. Gate: revert if reader load did not drop.
