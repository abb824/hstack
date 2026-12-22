---
when: Agreed scope must be cut into ordered batches before building; work spans more than one PR.
---
# Plan
1. Check the base: `gate_cmd` on `base_branch`. Gate: green, or a batch-0 fix is planned first.
2. Understand the code involved (subagents read, you get conclusions) → `understand`; shape anything that crosses a module boundary → `architect`. Gate: sketch exists for boundary-crossing work.
3. Prove claims the plan makes about existing code → `blast-radius` (only for claims that matter). Gate: each claim proven or marked unproven.
4. Write the plan file → `plan-batches`: dependency order, thin end-to-end slices, owned files, seams, risk flag, pilot first. Gate: ≤ `max_open_batches` open at once; each batch fits one worker and one short brief.
5. Human go (one card). Gate: go recorded.
