# Authoring hstack skills

Rules every skill in this repo follows. Read this before writing or changing one.

## Shape
- One folder per skill: `skills/<name>/SKILL.md`, optional `references/` and `scripts/`.
- Frontmatter: `name` (kebab-case, same as folder) and `description`, wrapped in single
  quotes (it contains colons; double any inner `'`). `scripts/lint-skills.sh` parses it as YAML.
- `description` is a trigger, not a summary: "Use when …". Max ~60 words. End with a few
  natural-language triggers in English AND French, in quotes, e.g.
  `Triggers: "review this", "relis la PR", "fais une revue".`
- Put the rules that must survive context compaction at the top of the body: after
  compaction only the first few thousand tokens of a loaded skill come back.
- Every description is loaded on every turn. Keep the kit's total small
  (`scripts/context-bill.sh`), and prefer fewer, focused skills: two or three relevant
  skills per task help; four or more at once help much less.
- Body under ~120 lines. Long procedures, checklists and examples go to `references/`
  and are read only when the step needs them (keep the always-loaded part small).
- Sections, in this order:
  1. `# <Name>` + one paragraph: what it produces and why it exists.
  2. `## When not to use` (1 to 3 bullets, point to the right skill).
  3. `## Steps`: numbered, imperative. Each step ends with a `Gate:` line saying what
     must be true before the next step. Use the gate words PASS / FAIL / BLOCKED.
  4. `## Output`: exactly what the skill returns or writes, and where.
  5. `## Cost`: cheap / medium / heavy, and what makes it heavier.

## Measure before you add
A new or changed skill ships with trigger evals in `evals/triggers/<skill>.json` (English
and French prompts, near misses included). A skill that does not beat "no skill" on its
evals is merged or cut (`docs/EVALS.md`).

## House rules (they win over anything copied from upstream)
- Divide and conquer. Give each unit of work to its own subagent with a short brief
  (`templates/agent-brief.md`): file pointers, never pasted content. Subagents return
  conclusions, not file dumps. The orchestrator keeps its context small. One writer
  per area; readers in parallel. Role limits live in `agents/*.md`, not in prose.
- The project policy decides. Read `.hstack/policy.md` (keys below) instead of
  hard-coding a default. If the file is missing, use the defaults below.
- Human-facing text (summaries, cards, release notes, questions) is written in
  `lang`. Code, commits and skill files stay in English unless `code_lang` says otherwise.
- Ask the human only through decision cards (`templates/decision-card.json`), batched,
  with a pre-selected recommendation. Only data, money, permissions, scope and
  irreversible actions block. Design choices never block.
- Never: write secrets, touch production, force-push a shared branch, loosen a gate,
  delete without confirmation, send a message to a person outside the run without
  policy permission.
- A gate is proved by running something on the real artifact at an exact SHA, by an
  agent that did not write the code. Self-reports, "it compiles" and CI alone are not proof.
- Base must be green. No "known red".
- No project-specific content: no company, client, product, people, hosts or domain words.

## Policy keys (`.hstack/policy.md`) and defaults
| key | default | meaning |
|---|---|---|
| `lang` | `en` | language of everything a human reads |
| `code_lang` | `en` | language of code, commits, PR bodies |
| `gate_cmd` | none | the command that must be green before "done" |
| `base_branch` | `main` | where batches start (can be an integration branch) |
| `max_open_batches` | `3` | WIP limit per stage |
| `max_agents_per_run` | `12` | subagents per run before the orchestrator stops and sends a card |
| `gate_cmd_fast` | none | quick check workers run between edits |
| `pr_draft_until_verified` | `true` | open PRs as drafts until verify-change PASS |
| `pr_extra_sections` | `[How to test]` | required PR body sections |
| `authority.dev` | `human` | who merges/deploys to dev: `human` or `agent-behind-gates` |
| `authority.staging` | `human` | always human unless the lead writes otherwise |
| `authority.prod` | `human` | always human |
| `outward_actions` | `ask` | `ask` or an allow-list of `pr-comment`, `team-chat`, `ticket`, `e-mail`; anything not allowed is drafted in `<state_dir>/outbox/` |
| `tracker` | `ask` | which work gets a ticket |
| `models` | `inherit` | subagent model; `inherit` = same as the session, never silently smaller |
| `risky` | `[data, money, permissions, schema, migrations, auth]` | what makes a batch at-risk; an entry `<glob>: <specialist>` pins a path to a review specialist |
| `seams` | `[]` | named places where separately built parts meet |
| `state_dir` | `.hstack/state` | batch cards, verdicts, checkpoints |
| `decisions` | `.hstack/state/decisions/` | where decision cards are written |

## Shared files you can point to
- `templates/`: decision-card.json, dependency-register.md, acceptance-scenarios.md,
  qa-plan.json, pr-body.md, fix-pr-body.md, runbook.md, agent-brief.md, preflight.md, CLAUDE.md
- `scripts/`: deploy-check.sh, env-diff.sh, weekly-metrics.sh, leak-scan.sh
- `hooks/`: see `docs/HOOKS.md` (core pack: green-gate, frozen-plan, secret, test-integrity, no-verify, no-filtered-test-output; unattended pack: + destructive, report, precompact)
- `scripts/quiet-run.sh`: run any gate or test command, read a summary, keep the full log
- `skills/hstack/principles.md`: the principles, read on demand
- `skills/hstack/worker.md`: what every worker agent reads first
- `agents/`: `hstack-worker`, `hstack-reviewer`, `hstack-verifier`, `hstack-reader` (role limits enforced by tools, worktree isolation, turn caps)

## Upstream material
Much of this kit is derived from pstack (MIT; see NOTICE.md). When you adapt upstream
text: keep the idea, drop the ceremony, apply the house rules above, and keep any
copyright header in copied scripts. Do not name pstack or its authors in skill bodies;
provenance lives in NOTICE.md.

## State layout (`state_dir`, default `.hstack/state/`)
Skills share these paths. Add a path here before a skill writes somewhere new.
| Path | Written by | Holds |
|---|---|---|
| `scope.md`, `intake.md` | scope-and-decisions | agreed scope with IDs (`P-03`), restated requests |
| `decisions/D-nnn.json`, `decisions/digest-YYYY-MM-DD.md` | scope-and-decisions, any skill that escalates | decision cards, daily digest |
| `dependency-register.md` | dependency-register | outside inputs (`R-xx`) with owners |
| `acceptance/<batch>/{scenarios.md, qa-plan.json, FROZEN}`, `acceptance/<batch>.verif.md` | acceptance-scenarios (`scripts/coverage-check.py --freeze` writes FROZEN with commit SHA + sha256 digest) | frozen plan; criterion → test map and verified SHA |
| `plan.md`, `batches/<id>.json` | plan-batches (then verify-change, land, qa-triage update the card; converge appends new batches and a `## Convergence` section) | batch order; batch card: scope IDs, `depends_on`, owned files, seams, risk, pilot, status, sha, author/verifier ids, qa_verdict, round |
| `sketches/<topic>.md`, `notes/<topic>.md` | architect, understand | shapes and accepted deviations; cited answers |
| `runs/<run-id>.md`, `runs/<run>/{<batch>-brief.md, <batch>-report.md, review-*.diff}` | fan-out, workers, review | unit table (resume point), brief extracts, full worker reports, review packages |
| `reviews/<batch>-<sha>.md`, `reviews/stage-<name>-<sha>.md` | review | findings |
| `verdicts/<id>.json` | verify-change | PASS / PASS+NOTES / FAIL with head, base, patch-id |
| `landings/<stage>.md`, `deploys/<env>.json` | land, deploy-check | what merged, what runs where |
| `releases/<release>/` | release-readiness | runbook, env diff, notes, demo script |
| `triage-patterns.md` | qa-triage, babysit-pr | learned non-code failure patterns |
| `flaky.tsv` | verify-change (`verdict.sh flaky`), qa-triage | tests that passed only on rerun: test, sha, date |
| `metrics/<yyyy-ww>.md` | lessons-to-checks | weekly numbers |
| `outbox/` | any skill | outward messages waiting for the human to send |
| `active-batch` | orchestrator | batch id the test-integrity guard checks `owned` against (or env `HSTACK_BATCH`) |
| `checkpoints.log`, `logs/` | precompact hook, `scripts/quiet-run.sh` | compaction marks; full gate/test logs |
| `last-catch-up`, `trail/<run>.tsv` | catch-up, checkpoint | last report time; optional decision trail |

Batch statuses: `planned → building → in_review → verified → deployed → qa_passed`, or `blocked` / `needs_human`.
