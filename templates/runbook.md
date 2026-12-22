# Runbook: <release>

Prepared by an agent, checked by scripts, reviewed by a fresh agent. Executed by the human only.

- [ ] QA status green on release SHA `<sha>`
- [ ] Dependency register closed (no open row)
- [ ] `scripts/env-diff.sh` shows no gap between dev, pre-prod, prod (names only)
- [ ] Backup taken and restore tested

## Steps
1. Migrations, in order: …
2. One-shot scripts (dry-run first, then apply): …
3. Cron entries, each with the env vars its command needs: …
4. Upstream service versions required: …
5. Deploy `<sha>`, then `scripts/deploy-check.sh <sha> <container> <health_url>`.

## Rollback
…
