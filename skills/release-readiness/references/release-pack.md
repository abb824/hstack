# Release pack: commands and shapes

## Name-only dumps (never values)

```bash
# local env files
cut -d= -f1 .env.staging | grep -Ev '^\s*(#|$)' | sort -u > names.staging
# remote host (the human runs this if agents have no access)
ssh <host> "cut -d= -f1 <path>/.env" | sort -u > names.prod
# container environment
docker exec <container> env | cut -d= -f1 | sort -u > names.dev
scripts/env-diff.sh names.dev names.staging names.prod
```

Never `cat`, `printenv` or `env` without `cut`. If a value lands in a file, delete the
file and say so in the checklist.

## Scheduled jobs check

For each environment:
1. List the jobs (`crontab -l`, the scheduler's config file, or the platform's job list).
2. For each job, list the variables its command reads (`grep -o '\$[A-Z_]*'` on the
   command and the script it calls).
3. Check those names exist in the job's own environment. Cron runs with a minimal
   environment, not the app's: a secret present in the app can be missing for the job.
4. Check every job the release needs is scheduled in the target environment, not only
   described in a doc.

Record one line per job: `job · env · vars needed · missing · scheduled yes/no`.

## Release notes shape (written in `lang`)

```
<Release name> · <date>
What changes for you
- <scope ID>: <one sentence a user would say>
Known limits
- …
Not in this release
- …
```

## Demo script shape (`demo.md`)

30 minutes, 5 to 8 journeys, on the dev environment at the release SHA. Pick the journeys
that cross roles and seams, not the easiest screens.

```
Demo · <release> · <sha short> · <env>
Before you start: <accounts by role>, <fixture IDs loaded>, <URL of the start page>

J1 (4 min) <journey name in plain words>
  As: <role>   Data: <fixture ID>
  Do: 1. … 2. … 3. …
  Look at: <the one thing that proves it works>
  Played by agent: <evidence pointer>
J2 …
After the demo: reply "go <env>" or list what bothered you.
```

## Checklist (`checklist.md`)

| Step | Result | Evidence |
|---|---|---|
| QA status + scripted E2E green on release SHA | PASS / FAIL / BLOCKED | status URL or verdict file |
| Dependency register closed | | register path |
| Env names: no gap | | env-names.txt |
| Scheduled jobs: vars present, scheduled | | job lines |
| Runbook read cold by a fresh agent | | its empty list |
| Release notes trace to scope IDs | | release-notes.md |
| Demo journeys played | | evidence per journey |
| Human go | | decision card ID |
| deploy-check after human deploy | | script output |
