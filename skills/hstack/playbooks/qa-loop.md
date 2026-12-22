---
when: A tester, QA agent or QA run reported results on a deployed stage.
---
# QA loop
1. Collect verdicts; classify each failure code / plan / data / environment / tester → `qa-triage`. Gate: every failure tagged before anything changes.
2. Code failures → bug-fix playbook; each becomes a scripted E2E test in the fix PR. Gate: test red before, green after.
3. Plan / data / environment failures → fix and rehearse locally → `qa-triage`. Gate: rehearsal passes before handing back.
4. Redeploy via integrate-and-deploy; ask for a replay of failed tests and their dependents only. Gate: round + 1; 3rd failure on one batch → decision card.
