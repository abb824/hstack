---
when: One planned batch must become a verified PR.
---
# Build a batch
1. Spawn one worker in its own worktree from `base_branch` with `worker.md` + `templates/agent-brief.md` → `fan-out`. Gate: brief names scope IDs, frozen scenarios, owned files, gate.
2. Worker implements and tests the frozen scenarios. Gate: `gate_cmd` green (green-gate hook), proved on the real surface.
3. Open the PR → `open-pr`. Gate: How to test present; draft per policy.
4. Review by a fresh agent (spec + diff only) → `review` tier 1; tier 2 with `blast-radius` if the batch is at risk. Gate: no blocking finding; ≤ 2 fix rounds, then a card.
5. Verify at the exact SHA by a non-author → `verify-change`. Gate: PASS on head SHA.
