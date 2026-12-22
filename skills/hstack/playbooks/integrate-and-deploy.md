---
when: Verified PRs of one stage must reach a non-production environment (dev).
---
# Integrate and deploy (dev)
1. Check authority for this environment → `land`. Gate: policy grants the agent, else hand the steps to the human.
2. Integrate on the stage branch in deploy order; full suite after each PR → `review` (stage review). Gate: green after every PR.
3. Merge the contiguous verified run, head-guarded, read back → `land`. Gate: patch-id unchanged or re-verified.
4. Verify the integrated SHA → `verify-change`, then check nothing agreed was left unbuilt → `converge`. Gate: PASS on the exact SHA that ships; missing work appended as new batches, not shipped as done.
5. Deploy (project script), then → `deploy-check`. Gate: running SHA = expected, migrations applied, smoke passes.
6. Post a `deployed: dev <sha12>` comment on each PR and the batch cards → `catch-up`. Gate: one stage at a time; the next waits for this one's QA verdict.
