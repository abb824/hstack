# Shape of the generated verify skill

The generated `.claude/skills/verify/SKILL.md` is read cold, mid-task, by an agent that has
never seen the app. Every section is grounded in what the interview found. Use shell
variables (`$RUN_ID`, `$BASE_URL`, `$EXPECTED_SHA`) for values that change per run, never
angle-bracket placeholders.

## Frontmatter
`name: verify`. A `description` that names the app's surface and says when to use it
("Use to launch and drive <the web app / the CLI / the API> as a user: …"). Without
frontmatter the skill never registers; with `disable-model-invocation` agents cannot call it.
At the repo root, a project skill named `verify` replaces the built-in one that only the
user can invoke.

## Launch
- The exact command that starts the app for verification, and how to tell it is ready.
  Ready means usable (a real request or page load succeeds), not that a process answers:
  a database health check can pass while its init scripts still run.
- It reaches a usable state from an empty data dir, migrations and seed included.
- Isolation: its own ports, data dir and browser profile per run (`$RUN_ID`). If two
  instances cannot run side by side, say so, and refuse to drive an instance this run did
  not start.
- Remote mode: for a shared environment (dev), Launch is replaced by `$BASE_URL` and the
  skill never starts or stops anything there.
- A short-lived CLI or TUI has no server: build once, then run each drive in its own
  isolated PTY or tmux session.
- When an irrelevant missing asset blocks startup (a sample config, an unused static dir),
  the skill may create it, marked as verification scaffolding, and remove it in Cleanup.

## Doctor (read-only)
One command that answers "is this instance worth driving?", one line per check, non-zero
exit on any failure:
- process up and the port owned by the process this run started (local mode);
- **running build = expected SHA**: a version endpoint, the image label
  `org.opencontainers.image.revision`, `--version` output or a build stamp, compared with
  `$EXPECTED_SHA` (default `git rev-parse HEAD`);
- migrations applied, seed present, each role's test account can sign in.
Agents run it before the first drive, after any failed drive, and whenever anything looks
off. If the doctor cannot see a failure (a stuck UI on a healthy process), reset to a known
state or relaunch.

## Accounts
A table: role, how to sign in on this surface (dev-only passwordless login route, seeded
user, token read from an env var by name), what that role must not see. Never write a
credential or a real person's account in the skill. Shared environments use generated
fixtures only, never real customer data.

## Drive
- The harness recipe with real selectors and commands from this repo, not examples.
- Stable handles first: ARIA roles and names, data attributes, routes, prompt strings.
  Never coordinates or tab order.
- Wait for a state (an element, a status, a log line), never a fixed sleep.
- Multi-account: one isolated session per role (separate browser contexts, cookie jars or
  tokens) in the same run, so a round trip A → B → A runs without signing out.

## Evidence
- Where proof goes, e.g. `artifacts/verify/$RUN_ID/<feature-id>/` (gitignored), tagged with
  feature ID, entry point and SHA.
- Proof standards: drive the real user path, never internal setters or test-only
  endpoints; capture the action and the resulting state; check side effects (rows, files,
  messages sent) through a second read-only view; mocks only where a production boundary
  already isolates the external system; when the safe path is a dry-run or test mode,
  observe what it really skips (files, network) instead of trusting its name.
- UI screenshots at 2x device scale, light and dark when the app has both.

## Cleanup
Kill what this run started, by recorded PID or container ID, never by process name. Remove
scratch data and scaffolding. Evidence survives cleanup, at the path Evidence names.

## Helpers
Every helper script is executable, idempotent, and its invocation is shown in the skill
body. A helper the reader has to reverse-engineer is not a helper.
