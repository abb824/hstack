---
when: Weekly upkeep, or when agents keep tripping on stale instructions, duplicated logic or dead code.
---
# Gardening
Drift that per-PR gates never see. Small batches, one reader per area, no new features.
1. Readers scan in parallel (one `hstack-reader` per area) → `fan-out`: CLAUDE.md and docs lines that are no longer true, logic duplicated across modules, dead flags and unused exports, tests that mock the thing they test, skipped or flaky tests (`<state_dir>/flaky.tsv`). Gate: each finding has a file:line and evidence.
2. Rank by how often agents hit it (review files, triage patterns) and cut into small batches → `plan-batches`. Gate: no batch changes behavior.
3. Build each batch → build-batch playbook, `refactor` rules for structure changes. Gate: pin green, `gate_cmd` green.
4. Turn any repeated cause into a check → `lessons-to-checks`. Gate: rule → enforcer table updated.
