# Hooks

Hooks turn the kit's hard rules into code. A prompt says "never skip a test"; a hook
makes the skip fail. They are opt-in, per project: `init` (step 4) shows the exact
`.claude/settings.json` entries and writes them only after you say yes.

All hooks are bash + python3 (standard library only), read the hook JSON on stdin, make
no network calls, and finish in well under a second (except `green-gate`, which runs
your `gate_cmd`). They match strings: they stop habits and shortcuts, they are not a
security boundary. For hard stops, add permission `deny` rules too.

## Packs

| Pack | Hooks | When |
|---|---|---|
| core | green-gate, frozen-plan-guard, secret-guard, test-integrity-guard, no-verify-guard, no-filtered-test-output | every repo that uses hstack |
| unattended | core + destructive-guard, report-guard, precompact-checkpoint | runs where you are away: night runs, long fan-outs |

## The hooks

| Hook | Event | Matcher | Blocks (exit 2) or asks | False-positive escape |
|---|---|---|---|---|
| `green-gate.sh` | Stop | none | Refuses "done" once while `gate_cmd` is red and the tree changed. Skips, with a note, during a merge, rebase, cherry-pick or revert. | Fix or quarantine the test with a ticket. No "known red". |
| `frozen-plan-guard.sh` | PreToolUse | `Edit\|Write\|MultiEdit` | Edits under a folder that holds a `FROZEN` file (frozen acceptance plans). | An approved decision card; the orchestrator unfreezes, edits, re-freezes. |
| `secret-guard.sh` | PreToolUse | `Edit\|Write\|MultiEdit\|Bash` | Secret-shaped values (API keys, tokens, private keys) in a file or command. | The human sets the secret; code references it by name. |
| `test-integrity-guard.sh` | PreToolUse | `Edit\|Write\|MultiEdit\|Bash` | Deleting or moving away test files; adding `.skip` / `.only` / `xit` / `xdescribe` / `@pytest.mark.skip` / `pytest.skip()` / `t.Skip` / `@Disabled` / `#[ignore]`; removing test cases; editing test-runner config (jest, vitest, playwright, cypress, mocha config, `conftest.py`, `pytest.ini`, `sitecustomize.py`, `passWithNoTests` / ignore patterns in `package.json` or `pyproject.toml`). Message: impossible test → report BLOCKED. | List the path in the active batch card's `owned` (`<state_dir>/batches/<id>.json`; active id from `$HSTACK_BATCH` or `<state_dir>/active-batch`). |
| `no-verify-guard.sh` | PreToolUse | `Bash` | `--no-verify` (and prefixes), `git commit -n`, setting or unsetting `core.hooksPath` (config or `-c`), `HUSKY=0`, `HUSKY_SKIP_HOOKS`, pre-commit's `SKIP=`, changing files in `.git/hooks` or `.husky`. | Rephrase a commit message that names a flag. A broken git hook is reported BLOCKED; the human fixes it. |
| `no-filtered-test-output.sh` | PreToolUse | `Bash` | Piping `gate_cmd`, `gate_cmd_fast` or a known test / typecheck / lint runner into `head`, `tail`, `grep`, `rg`, `sed`, `awk`, `cut`, `sort`, `uniq`, `wc`, `jq`, `less`, `more`. | Run `scripts/quiet-run.sh <cmd>`, or redirect to a file and filter the file in a second command. |
| `destructive-guard.sh` | PreToolUse | `Bash` | Asks (permission `ask`) before: `rm -r` outside the worktree, scratch or temp dirs (build folders like `node_modules`, `dist` pass); force-push; remote branch delete; `reset --hard`, `clean -f`, `checkout .` / `restore .` with uncommitted work; `stash drop/clear`; SQL `DROP`, `TRUNCATE`, `DELETE` / `UPDATE` without `WHERE`; `migrate reset/fresh`, `db:drop`, `manage.py flush`, `--force-reset`; `terraform destroy`, `kubectl delete`, `helm uninstall`, docker volume deletes; `${IFS}` or base64-to-shell tricks. Commit and PR message text is ignored. | Approve the prompt. A run with no human to answer cannot pass it: plan unattended work so it never needs these. |
| `report-guard.sh` | SubagentStop | none | An `hstack-worker` or `hstack-verifier` stops without `STATUS:`, `SHA:` and `Gate:` lines (worker.md report block). Sent back once with what is missing; never loops. | Add other agent types with `HSTACK_REPORT_AGENTS=type1,type2`. |
| `precompact-checkpoint.sh` | PreCompact (+ SessionStart `compact`, optional) | `manual\|auto` | Never blocks. Appends time, trigger, branch, head, active batch and run file to `<state_dir>/checkpoints.log`; adds keep-these lines to the compaction summary. Under SessionStart `compact` it tells the agent to re-read `CONTEXT.md`, `TODO.md`, `CLAUDE.md`, the policy and the latest run file. | n/a |

## Turning one off

- For a session: start Claude Code with `HSTACK_HOOKS_OFF=<hook-name>[,<hook-name>]`
  (or `all`) in its environment. The agent cannot set it from a Bash call: hooks run
  with Claude Code's environment, not the command's.
- For the repo: remove its entry from `.claude/settings.json`.
- Never let an agent edit `.claude/settings.json` or the batch card's `owned` to get
  past a hook. Both are the orchestrator's or the human's call; review them in the diff.

## Agent-shaped test output: `scripts/quiet-run.sh`

```bash
scripts/quiet-run.sh npm test
scripts/quiet-run.sh 'npm run -s typecheck && npm test --silent'   # one string runs in bash -c
QUIET_RUN_LINES=60 scripts/quiet-run.sh pytest -x
```

Prints `PASS` or `FAIL` with exit code and time, the summary and count lines, and on
failure the first 30 failing lines (assertion, error, location). The full output goes to
`<state_dir>/logs/<timestamp>.log`; read or grep that file when you need more. The exit
code is the command's own. Workers run their covering tests through it (worker.md rule 9).

## Writing a new hook

- Read stdin JSON with python3; exit 0 on unparseable input unless the hook guards
  something destructive (then ask).
- Block with exit 2 and a stderr message that says what to do instead. Ask with
  `{"hookSpecificOutput":{"hookEventName":"PreToolUse","permissionDecision":"ask","permissionDecisionReason":"…"}}`.
  Stop and SubagentStop block with `{"decision":"block","reason":"…"}` and must check
  `stop_hook_active` so they never loop.
- Support `HSTACK_HOOKS_OFF`, name the escape in the header comment, and add a row above.
- Test block and allow payloads before you ship; `bash -n` with macOS `/bin/bash` (3.2).
