# Resume storage

Pause and resume share one locator. `scripts/resume.mjs` resolves the project's Git common
directory and keeps checkpoints under `<git-common-dir>/hstack/resume/`. `latest.json`
points to the latest complete checkpoint and records the worktree, branch, timestamp,
note, and linked artifacts with content hashes.

What lives where:
- **State** (the truth): CONTEXT.md, TODO.md, `state_dir` (batch cards, decision cards,
  verdicts). Tracked in the repo, readable by any agent.
- **Checkpoint note** (a pointer): what the pausing agent knew that is not yet in the
  state files, plus links to them. Never a second copy of the state.

Git worktrees of the same repository share the locator, and Git never commits its
contents. It does not survive deleting or recloning the repository; before that, move what
matters into the tracked state files.

## Write a checkpoint

1. `node scripts/resume.mjs begin --project <worktree>` prints a new checkpoint directory.
   Write `resume.md` there: intent, verified progress, unverified claims, current state,
   resume point, first action, gotchas.
2. Link CONTEXT.md, TODO.md, the batch cards you own, and any artifact the human asked to
   keep (questions, checklist, procedure: exact wording and order). Reuse existing files;
   do not make competing copies. For a worktree that will be removed, save the requested
   material in the checkpoint directory instead.
3. `node scripts/resume.mjs publish --project <worktree> --note <resume.md> --artifact <file> ...`.
   Register every local link in the note as an artifact. Link rules: an inline Markdown
   link whose destination is the path, bare or as `<path>`, no square brackets in the link
   text, no title after the path. Reference-style links are not read. Paths are relative to
   the note or absolute, and percent-decoded (write `%` as `%25`). Wrap paths with spaces
   or parentheses in angle brackets. Links inside code spans and fenced blocks are ignored.
   The command checks ownership, links and hashes before atomically replacing
   `latest.json`. A failed publish is not a ready checkpoint.
4. `node scripts/resume.mjs read --project <worktree>` and open the note and artifacts.
   Published checkpoints are immutable; a later pause uses a new `begin`.

`begin` keeps concurrent writers' files apart. `publish` replaces one shared pointer; the
last complete publish wins. Keep the returned directories when several tasks must stay
separately resumable. The pointer is a locator, not a scheduler or a lock.

## Read a checkpoint

`node scripts/resume.mjs read --project <worktree>`, using only the project directory.

| Exit | `kind` | Meaning | Do |
|---|---|---|---|
| 0 | `checkpoint` | Note and artifacts verified | Open them, then the state files |
| 2 | `missing` | No pointer | Rebuild from state files, git, PRs |
| 1 | `unavailable` | Malformed, changed or incomplete | Diagnose the named gap; never ignore it |

An artifact that changed since the pause is reported as changed, not silently accepted as
the saved version. None of these commands pauses a running task.
