# Decision trail (optional, for long unattended runs)

One TSV file, one row per decision. Cells stay on one line. Evidence is a pointer, never a
paragraph. Start from `decision-log-template.tsv` or let `scripts/log.sh` write the header.

| Column | Content |
|---|---|
| `ts` | ISO 8601, stamped by the script |
| `phase` | Phase or batch |
| `decision` | What was chosen or done, one line |
| `why` | The reason in plain words |
| `evidence` | Commit SHA, PR number, `file:line`, artifact or screenshot path |
| `result` | `gate green`, `reverted`, `BLOCKED`, `open`, … |

```bash
bash <skill>/scripts/log.sh .hstack/state/trail/<run>.tsv batch-12 \
  "dropped the worker's result" "its screenshots were blank" "worktree reset" "re-run queued"
```

Call the script directly or through a shell function: a command held in a variable fails
in zsh. The script strips tabs and newlines, guards cells that a spreadsheet would read as
formulas, and adds the file to the repo's local `info/exclude` (never `.gitignore`). Use
`git add -f` to commit it when a reviewer needs the trail to trust the result.

Rules:
- Log forks, pivots, reverts with their trigger, verified units, blockers, gate fixes. Not
  every action.
- Append-only. A wrong row gets a new row that supersedes it.
- A new run (pickup, new chat, replacement agent) writes a first row with phase `start`
  naming the `ts` range of earlier rows it did not write. Before appending in a later turn,
  read the last rows to see whether another run wrote since.
- The trail does not replace CONTEXT.md, TODO.md or batch cards; it explains how the run got
  there.
- At the end of the run, optionally check your own rows: each maps to a real action and
  its evidence resolves. Supersede wrong rows; never edit them. No second-model audit by
  default.

Read it with `column -s$'\t' -t <file>`.
