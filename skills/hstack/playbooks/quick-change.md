---
when: A contained change (one or two files, obvious test, no risky area), a typo, a config tweak.
---
# Quick change
No plan file, no cards, no fan-out. Ceremony costs more than the change.
1. Restate the goal in one line. Gate: the change is contained and touches nothing in policy `risky`; otherwise switch to build-batch.
2. Make the change on a branch from `base_branch`. Gate: `gate_cmd` green.
3. Run it on the real surface once (page, command, endpoint). Gate: observed the expected result.
4. `open-pr` (small) or commit, per policy. Gate: How to test present.
