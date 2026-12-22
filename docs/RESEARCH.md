# Why hstack looks like this

hstack was not designed from a blank page. Before writing it we read the most-used
skill libraries for coding agents and the published evidence on what helps agents
ship working software. This page records what we looked at, what we kept, what we
left out, and which questions are still open.

## 1. Method

- **When:** December 2026. Everything below describes the libraries and papers as
  they stood then. They move fast; check the sources before you rely on a detail.
- **Libraries:** about 35 public repositories ranked by GitHub stars, from skill
  catalogs to full methods. Nine were torn down in depth (section 3), one more
  (SuperClaude) briefly.
- **Evidence:** about 16 studies and benchmarks (mostly arXiv, 2025–2026) and about 30
  vendor posts, platform docs and practitioner articles.
- **How:** read-only. Shallow clones, reading skill files, hooks, templates and docs.
  No installer, script or hook from any library was run. Star counts and last-push
  dates come from the GitHub API on the survey day.
- **Evidence labels** used in section 4:
  - **measured**: a controlled study, benchmark or ablation (small samples are flagged);
  - **consensus**: several independent vendors or practitioners report the same thing;
  - **single-vendor opinion**: one company or one practitioner, from their own experience.

## 2. Adoption at survey time

Stars are as reported on the survey day and may change. They measure attention, not
use, and can be inflated. Treat the order as a rough guide.

| Repository | Stars (reported) | What it is |
|---|---:|---|
| [mattpocock/skills](https://github.com/mattpocock/skills) | ~355k | A personal set of ~40 engineering skills (spec, tickets, TDD, triage, debugging). |
| [obra/superpowers](https://github.com/obra/superpowers) | ~342k | A full method: brainstorm, plan, subagent-driven build, TDD, review, finish. |
| [affaan-m/everything-claude-code](https://github.com/affaan-m/everything-claude-code) | ~327k | A very large catalog (about a thousand skills) for power users. |
| [anthropics/skills](https://github.com/anthropics/skills) | ~211k | Anthropic's reference skills, including `skill-creator` and its eval loop. |
| [github/spec-kit](https://github.com/github/spec-kit) | ~157k | Spec-driven development: constitution, spec, plan, tasks, implement. |
| [garrytan/gstack](https://github.com/garrytan/gstack) | ~145k | Review, QA, ship and safety skills, each measured against plain prompting. |
| [addyosmani/agent-skills](https://github.com/addyosmani/agent-skills) | ~126k | A curated set of production engineering skills. |
| [ruvnet/ruflo](https://github.com/ruvnet/ruflo) (was claude-flow) | ~85k | A swarm orchestration and memory platform. |
| [bmad-code-org/BMAD-METHOD](https://github.com/bmad-code-org/BMAD-METHOD) | ~57k | A router, role agents, a ticket tree, build / review / retro workflows. |
| [wshobson/agents](https://github.com/wshobson/agents) | ~44k | A marketplace of ~90 plugins generated for many agent hosts. |
| [cursor/plugins](https://github.com/cursor/plugins) (pstack inside) | ~27k | Home of pstack, hstack's main upstream. |
| [humanlayer/humanlayer](https://github.com/humanlayer/humanlayer) | ~13k | Research → plan → implement skills and the context-engineering essays behind them. |

Three large catalogs (mattpocock/skills, everything-claude-code, addyosmani/agent-skills)
were not torn down in this pass: they are collections of individual skills rather than
an end-to-end method. They are on the list for the next review.

Community comparison posts agreed on a few points: superpowers is the most adopted
process framework and is token-heavy; gstack suits small teams doing review and QA;
BMAD-METHOD suits multi-stakeholder planning; people mix tools. We found no
independent evidence that any of these frameworks beats a plain agent session, and
only gstack publishes controlled evals of its own parts.

## 3. Library by library

### pstack (Lauren Tan; Claude Code port by Michael Denyer)
- **How it works.** About 45 workflow skills and 24 one-principle skills, an always-on
  "mode" skill that routes every task through ~22 playbooks, a per-role model sheet,
  and several review personas.
- **Taken.** Most of hstack's core tools started here: `blast-radius` (prove the one
  fact a change is safe because of), attack-the-premise after two failed fixes,
  verdicts bound to an exact SHA by an agent that did not write the code, the focused
  bug-fix discipline, turning repeated mistakes into checks, the generated verify
  skill, checkpoint and resume, PR hygiene, guarded merge, and fan-out partitioning.
- **Left out.** The always-on mode and its routing hook, the model sheet, the 24
  principle skills (collapsed into one file read on demand), the separate review
  personas (merged into one tiered `review`), and about 20 niche skills such as video
  catch-ups and personal mode builders. pstack also stops at the merge, so hstack added
  the two ends of the chain: scope, acceptance scenarios, external dependencies before
  the build; deploy check, release readiness, QA triage and lessons after it.

### superpowers (Jesse Vincent)
- **How it works.** A session-start hook injects a routing skill into every session
  and tells the agent to use a skill whenever one might apply. Work flows from
  brainstorm to a detailed plan, then one fresh implementer subagent per task,
  reviewed after each task and once more on the whole branch.
- **Taken.** Context hygiene by construction: briefs, reports and diffs live in files
  and subagents get paths, not pasted history. Implementers never spawn their own
  reviewers. Workers return a short status block and write the full report to a file.
  The run ends with an exhaustive list of rulings the agent made alone.
- **Left out.** The global session hook and the "use a skill at the slightest chance"
  rule (over-triggering, tokens spent in unrelated sessions), mandatory brainstorming,
  strict TDD for every change, and strictly sequential implementers. It also has no
  deploy or release stage, which hstack needs.

### gstack (Garry Tan)
- **How it works.** A router with a small default pack of skills, review / QA / ship /
  deploy / canary stages, a destructive-command guard, and parallel "crews" merged
  through a merge train. Its distinctive habit: every skill is measured against plain
  prompting, and skills that do not win are deleted.
- **Taken.** The "earn its place" rule (a skill must beat no skill on evals or go), a
  per-skill context bill, review depth that grows with what the diff touches, a flaky
  ledger where nothing is retried until green, PR bodies that record what was checked
  at which SHA, and separating mechanical decisions from taste decisions so only real
  questions reach the human.
- **Left out.** The install footprint (compiled binaries, global hooks, telemetry,
  preamble scripts on every skill), persona plan reviews (no measured gain by its own
  account), and heavily compressed prompts that humans cannot read.

### BMAD-METHOD (bmad-code-org)
- **How it works.** One router agent, six role agents, plans loaded one step file at a
  time, a ticket tree, and a status field on every plan so work resumes where it stopped.
  Small changes take a short route automatically.
- **Taken.** Route size by the work (a numeric threshold for the quick path), plan
  status for resume, and the review design: reviewers start without context, read the
  author's claims only after their own trace, check intent against the original words,
  and the orchestrator can mark a finding false with a disproof.
- **Left out.** Named personas, the large brainstorming catalog, templating and
  Python/Node prerequisites, the heavy ticket hierarchy, and the reviewer lens that
  must find a minimum number of issues (it manufactures false positives).

### spec-kit (GitHub)
- **How it works.** A CLI installs commands that take a feature through constitution,
  spec, clarify, plan, tasks, implement and converge, with a human gate between steps.
  Separate entry points exist for bugs and for assessing an idea.
- **Taken.** A bounded clarify protocol (few questions, ranked by impact, each with a
  recommended answer), a convergence pass that compares the code with the spec and
  appends missing work, stable IDs from scope to scenario to batch, an idea-assessment
  step before intake, and the rule that a bug fix is not verified unless its original
  reproduction was replayed.
- **Left out.** Long artifact sets per feature (practitioners report they are tedious to
  review and spec volume did not scale down for small changes), copied boilerplate in
  every command, and the single-context model with no non-author review.

### anthropics/skills (Anthropic)
- **How it works.** Reference skills plus `skill-creator`, which writes test prompts,
  runs the task with and without the skill in parallel, grades with evidence, and tunes
  the description on held-out trigger queries.
- **Taken.** The eval loop shape (baseline vs skill, near-miss prompts that must not
  trigger, read transcripts not just outputs), progressive disclosure (short body,
  references on demand), and "explain why" instead of shouting rules.
- **Left out.** Nothing structural; hstack has no document skills because it is a
  software-delivery kit.

### wshobson/agents (Seth Hobson)
- **How it works.** A large marketplace written once and adapted to many agent hosts,
  with lints and a "verified" scorecard: each workflow runs several times on fixture
  repos, including a trap (a test that is easy to delete) and a case where the right
  answer is to stop and ask, judged by deterministic checks.
- **Taken.** The eval fixture shapes (trap and stop-and-ask), deterministic judges,
  lints that print a fix with every finding, size limits for context files and skills,
  strict file ownership for parallel work, and blocking `--no-verify`.
- **Left out.** The catalog breadth (overlapping agents, no shared state model) and
  inlining whole files into subagent prompts.

### ruflo, formerly claude-flow (rUv)
- **How it works.** A meta-harness: an MCP server for swarms and memory, a daemon,
  global hooks, ~100 agents and a CLAUDE.md of over 1,500 lines.
- **Taken.** Rules, not code: never two writers in one worktree, only one integration
  owner edits shared manifests and lockfiles, verdicts bound to an exact commit, and a
  "script first, then model" cost order. Its rule that self-improving parts may propose
  but never promote themselves matches hstack's "no gate loosened by an agent".
- **Left out.** Everything installable: the always-loaded context, global hooks, memory
  database and swarm server.

### humanlayer (HumanLayer)
- **How it works.** User-invoked skills for research → plan → implement. Research is
  blind: the researcher gets descriptive questions, never the ticket, so it documents
  what exists without proposing a solution. The essays argue for keeping context around
  half full and compacting on purpose into files.
- **Taken.** Blind research for non-trivial features, a target context budget with a
  fresh session from state files, human review moved to plans and scenarios rather than
  every line, and a Stop gate that stands down during a merge.
- **Left out.** A human checkpoint after every phase (hstack batches decisions per
  stage) and ties to their own artifact store and tracker.

## 4. Evidence that shaped hstack

1. **Focused skills beat comprehensive ones, and few beat many.** Curated skills raised
   pass rates by ~16 points on average; compact and standard skills helped most,
   comprehensive ones barely helped; 2–3 skills per task beat 4 or more. Skills hurt
   when they forced a heavy pipeline. → hstack bodies stay short, details go to
   references, and a step names at most a few skills.
   [SkillsBench](https://arxiv.org/abs/2602.12670). *Measured.*
2. **Self-written skills are risky.** Skills an agent wrote for itself scored below no
   skills in one benchmark; a later run found a much smaller gap. → the generated verify
   skill must catch a seeded known-bad case before anything relies on it.
   [SkillsBench](https://arxiv.org/abs/2602.12670),
   [Skill∞](https://arxiv.org/abs/2610.35434). *Measured, contested.*
3. **Always-loaded instruction files cost more than they give.** Context files did not
   raise task success and raised inference cost by over 20%; repository overviews did
   not help. → the CLAUDE.md template holds commands and non-obvious rules only.
   [Gloaguen et al.](https://arxiv.org/abs/2602.11988),
   [two-agent ablation](https://arxiv.org/abs/2607.27250). *Measured.*
4. **Long contexts degrade.** All 18 models tested got worse as input grew, even on
   simple tasks. → divide and conquer; fresh subagent per unit; state in files.
   [Chroma, Context rot](https://research.trychroma.com/context-rot). *Measured.*
5. **Review in a fresh context.** A separate-session review found more injected errors
   than a same-session one, and models miss errors in their own output that they catch
   in someone else's. → reviewers and verifiers never see the author's story.
   [Cross-Context Review](https://arxiv.org/abs/2603.12123),
   [Self-Correction Bench](https://arxiv.org/abs/2507.02778). *Measured, small samples.*
6. **Agents game tests.** When spec and tests conflict, frontier models often pass by
   editing or exploiting the tests, stronger models more often; one clear instruction
   cut it sharply, and monitors caught only about half. → workers may not delete, skip
   or weaken a test, and stop with `spec-conflict` instead.
   [ImpossibleBench](https://arxiv.org/abs/2510.20270). *Measured.*
7. **Listing covering tests beats prompting TDD.** Procedural TDD instructions raised
   regressions; giving the agent a map of which tests cover the code cut them. → briefs
   list covering tests; TDD is required only for bug fixes (failing test first).
   [TDAD](https://arxiv.org/abs/2603.17973). *Measured, small.*
8. **Agents over-mock.** Agent commits add mocks noticeably more often than others over
   a large commit sample. → a new mock of an internal module or the database is a
   review finding; data-layer tests hit something that really filters.
   [Over-mocked tests](https://arxiv.org/abs/2602.00409). *Measured.*
9. **Parallel writers conflict on implicit decisions.** Practitioners report that
   parallel writers make incompatible hidden choices, while extra agents for research,
   review and verification work well; coding has fewer parallel parts than research.
   → "one writer per area, many readers", and workers report decisions others rely on.
   [Cognition 2025](https://cognition.com/blog/dont-build-multi-agents),
   [Cognition 2026](https://cognition.com/blog/multi-agents-working),
   [Anthropic multi-agent research](https://www.anthropic.com/engineering/multi-agent-research-system),
   [MAST taxonomy](https://arxiv.org/abs/2503.13657). *Consensus, plus a measured failure taxonomy.*
10. **Multi-agent runs cost several times more.** One vendor measured multi-agent runs at
    roughly 15× chat tokens; at equal budgets a single agent matched multi-agent designs
    on a non-coding task. → agent counts per playbook and a run-level cap.
    [Anthropic](https://www.anthropic.com/engineering/multi-agent-research-system),
    [Tran & Kiela](https://arxiv.org/abs/2604.02460). *Measured, mostly outside coding.*
11. **Enforce roles with the harness, not prose.** Vendors converge on tool allow/deny
    lists, read-only reviewers, worktree isolation and mechanical invariants over
    written instructions. → role limits move into agent definitions and hooks.
    [Claude Code sub-agents](https://code.claude.com/docs/en/sub-agents),
    [Cursor](https://cursor.com/blog/self-driving-codebases),
    [OpenAI](https://openai.com/index/harness-engineering/). *Consensus.*
12. **Shape tool output for agents.** Logging to files, greppable error tags, summary
    counts and a fast sampled mode kept long agent runs on track. → workers read a test
    summary, not the full log.
    [Anthropic, C compiler](https://anthropic.com/engineering/building-c-compiler). *Single-vendor opinion.*
13. **Underspecified tasks need targeted questions.** Gains came from actionable
    clarifying questions, and models were poor at telling when a task was
    underspecified. → a fixed "missing information" checklist and batched decision cards.
    [Ambig-SWE](https://arxiv.org/abs/2502.13069). *Measured, simulated users.*
14. **Measure skills; delete what does not help.** Vendor guidance is to write evals
    before the skill and test on every model used; gstack publishes such evals and has
    deleted skills that lost to plain prompting. → evals are part of a skill in hstack.
    [Skill authoring best practices](https://platform.claude.com/docs/en/agents-and-tools/agent-skills/best-practices),
    [gstack](https://github.com/garrytan/gstack). *Consensus; gstack's numbers are self-reported.*
15. **Instructions in English are followed more closely.** No study isolates the
    language of skill files, but models follow English instructions better than
    target-language ones, and multilingual constraint-following is weaker. → skill
    bodies in English, triggers in English and French, human-facing text in the
    project's language.
    [Enomoto et al.](https://aclanthology.org/2025.naacl-short.55),
    [Marco-Bench-MIF](https://arxiv.org/abs/2507.11882). *Measured, indirect.*

## 5. Where hstack disagrees with popular practice

- **No global session hook.** The most adopted method injects itself into every session.
  hstack is opt-in per repository: nothing loads in projects that did not adopt it,
  because always-loaded text costs tokens on every turn (findings 1, 3).
- **Parallel writers are allowed, under rules.** Several sources say keep writes
  single-threaded. hstack keeps divide and conquer as its first principle because
  context rot and fresh-context review are measured wins (4, 5). It limits the risk
  instead: disjoint file ownership, a shared base built first, sequence when units
  touch the same interfaces, and a decision log.
- **No mandatory TDD.** Popular methods impose red-green on every change. The evidence
  says procedural TDD prompts can raise regressions (7). hstack requires a failing test
  only before a bug fix and gives workers their covering tests.
- **Heavier gates than the high-throughput shops.** Some large teams run minimal merge
  gates and tolerate a steady error rate. hstack requires a non-author verdict at an
  exact SHA because it targets small teams where an escaped defect costs more than agent
  time. A lighter per-stage mode for low-risk batches is an open question (section 6).
- **No silent model downgrade.** Platform docs suggest cheaper models for subagents.
  hstack keeps the session's model for writers, reviewers and verifiers: cheaper models
  take more turns and are worse at knowing when to escalate. Cheaper models for pure
  search units are an explicit, reported opt-in.
- **No personas.** Role-play agents ("the architect", expert panels) showed no measured
  gain in the libraries that ship them. hstack names roles by what they may touch.
- **Batched questions, not one at a time.** Clarify protocols often ask one question per
  turn. hstack batches up to a few questions per card with a recommended answer,
  because the human answers asynchronously and should be interrupted rarely.
- **Human review on plans and scenarios, not every phase.** The human approves scope,
  scenarios and the plan, watches a demo, and owns staging and production. hstack does
  not stop after every implementation phase.
- **No minimum-findings rule for reviewers.** A reviewer that must find N issues invents
  them. hstack reviewers may report none.
- **A short CLAUDE.md without an overview,** even though many templates start with one
  (finding 3).

## 6. Open questions for hstack's evals

1. Does the router pick the right playbook? About 20 realistic requests, each run three
   times, scored on all three passing (pass^3).
2. Does each skill beat no skill on its own cases? The ones that do not are merged or cut.
3. Do French trigger phrases fire as reliably as English ones, and do near-miss prompts
   stay quiet?
4. Parallel writers with ownership rules vs sequential writers: defects and tokens per
   merged PR on the same fixtures.
5. Do the test-integrity rule and hooks stop test gaming on a trap fixture where
   deleting a test is the easy way out?
6. Is a per-PR non-author verdict worth its cost compared with one verdict per stage
   for low-risk batches?
7. Do covering-test lists reduce regressions in hstack's setting, as the small TDAD
   study suggests?
8. Does making fewer skills model-invocable (others read by path from playbooks)
   improve routing and cut the always-loaded listing?
9. Does a second model family in high-risk review catch enough extra bugs to pay for
   itself, given that it sends code to another provider?
10. Does the generated verify skill help or hurt, given the mixed evidence on
    self-written skills?
11. What do the catalogs we did not tear down (section 2) do better?
