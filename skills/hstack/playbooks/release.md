---
when: A tested build should go to staging or production. The human executes; agents prepare.
---
# Release (staging, prod)
1. Close the dependency register → `dependency-register`; confirm the release covers every scope ID → `converge`. Gate: no open row; converged.
2. Runbook, env-var name diff, release notes in `lang`, 30-min demo script → `release-readiness`. Gate: no env gap; runbook read by a fresh agent; QA green on the release SHA.
3. Human demo and go. Gate: explicit go.
4. Human promotes; the agent runs `deploy-check` read-only. Gate: expected SHA live, smoke passes.
