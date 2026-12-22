---
name: checkpoint
description: 'Use when pausing work, resuming after a break, compaction or restart, or running unattended. Leaves a checkpoint a cold agent can resume from, keeps state in the repo''s own files, and on resume verifies inherited claims instead of redoing work. Triggers: "pause here", "pick up where we left off", "resume", "on reprend", "mets en pause", "reprends là où tu t''étais arrêté".'
---

# Checkpoint

Makes a stop safe and a restart cheap. State lives in the repo's own files (CONTEXT.md,
TODO.md, `state_dir`), so any agent can pick up from them; the checkpoint note written by
`scripts/resume.mjs` is only a short pointer into those files plus what was in the
pausing agent's head. It exists because compaction and restarts drop facts, and agents
that resume from memory redo work or act on stale claims.

## When not to use
- "Keep going", "don't stop", "I'm away, keep going": do not pause; keep working and
  let `catch-up` report at decision points.
- Telling the human what happened while they were away: use `catch-up`.
- Handing a batch to the QA agent: use the batch card in `qa-triage`.

## Steps

### Pause
1. **Stop at a safe boundary.** Finish the current atomic step or back out of it. Start
   nothing new and stop nested subagents. Take no irreversible action to pause: no new
   PR, no push to a shared branch, no deploy.
   Gate: PASS when no step is half-applied.

2. **Make the work durable in the repo's own files.** Commit uncommitted edits as one
   `wip:` commit on the branch you own (say in one line if the tree is broken). Update
   CONTEXT.md (where things stand), TODO.md (next steps, open items) and every batch card
   you own in `state_dir` (state, SHA, `updated_at`). Do not create a second place for
   state.
   Gate: PASS when `git status` is clean in each worktree you touched and the state files
   carry this session's facts.

3. **Publish the checkpoint note.** Follow `references/resume-storage.md`:
   `node scripts/resume.mjs begin --project <worktree>`, write `resume.md` there (intent,
   verified vs unverified claims, resume point, first action on resume, gotchas), link
   CONTEXT.md, TODO.md and any artifact the human asked to keep, then `publish` with one
   `--artifact` per linked file, then `read`.
   Gate: PASS when `read` exits 0 and every linked file opens; a failed publish is not a
   checkpoint.

### Resume
4. **Read state before acting.** Run `node scripts/resume.mjs read --project <worktree>`.
   Exit 0: open the note and artifacts. Exit 2 (no pointer): start from CONTEXT.md,
   TODO.md, `state_dir`, `git log` and open PRs. Exit 1: diagnose the concrete gap; never
   ignore it or claim nothing was saved. Then re-read open decision cards and the last
   rows of the decision trail, if any. Reading past transcripts is a last resort, opt-in,
   current project only; parse a long one in a subagent.
   Gate: PASS when the resume point is named from files, not from memory.

5. **Diff done against pending.** Branch and worktree, `git log` and `git diff` against
   `base_branch`, PR and check states (`gh`), deployed SHAs, open todos. For a ruling by
   the human, find their own words; an agent's summary of it is not the ruling.
   Gate: PASS when each todo is tagged done, in flight or not started.

6. **Verify inherited claims, do not redo work.** For each "done" that the remaining work
   depends on, check it on the real artifact at its SHA: run `gate_cmd`, read the deployed
   SHA, open the PR. A previous agent's self-report is not proof. Do not re-run finished
   investigations.
   Gate: PASS when each inherited claim is confirmed or downgraded on the TODO list.

7. **Route.** Hand the remaining work to the right playbook through the router.
   Gate: PASS when the first action is under way.

### Unattended runs
Fill `templates/preflight.md` first (done looks like, proof, limits, what stops it). Post
one status line at the start of any phase over 10 minutes. For long runs, keep an
optional decision trail with `scripts/log.sh` (`references/decision-trail.md`): one row
per fork, pivot, gate or blocker, evidence as a pointer. It is append-only and stays out
of git unless a reviewer needs it. No second-model audit of the trail by default.

## Output
- Pause: a `wip:` commit, updated CONTEXT.md / TODO.md / batch cards, a published
  checkpoint. Reply: what is on disk, what was only in your head (now in the note), the
  commits, whether the tree is clean, the first action on resume.
- Resume: reply with where the previous agent stopped, what you inherited, what you
  re-checked and its result, what (ideally nothing) you redid, and the resume point.

## Cost
Cheap. Heavier on resume when the pointer is missing and state must be rebuilt from git
and PRs, or when many inherited claims need checking (delegate those checks).
