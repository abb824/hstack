---
when: End of a stage or run, or the same mistake showed up twice.
---
# Retro
1. Collect corrections and repeated failures → `lessons-to-checks`. Optionally one `hstack-reader` diagnoses the run itself (repeated dispatches, ignored playbook steps, pasted context, cost hot spots, skills that did or did not fire), citing state files and reports. Read `<state_dir>/flaky.tsv` too: a test that passed only on rerun is fixed at the source. Gate: a class counts after 2 occurrences.
2. Encode each at the highest level (architecture > type > lint > test > hook > doc); prove it fails on the past mistake. Gate: rule → enforcer table updated; prose that a check now enforces is deleted.
3. Report the weekly numbers (`scripts/weekly-metrics.sh`) → `catch-up`. Gate: numbers, not impressions.
