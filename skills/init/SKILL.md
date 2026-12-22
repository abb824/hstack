---
name: init
description: 'Use once per repository to adopt hstack, or to repair a broken setup: writes .hstack/policy.md, the state folders, the opt-in hooks and a short CLAUDE.md pointer, after asking the few questions that set the policy. Triggers: "set up hstack", "adopt hstack here", "installe hstack", "initialise le projet avec hstack".'
---

# Init

Sets a repository up for hstack. Nothing is global: hooks and rules apply to this repo
only, and only after the human says yes.

## When not to use
- The repo already has `.hstack/policy.md` and you only need to change one key: edit it.

## Steps
1. Look before asking. Detect: package manager and the real typecheck / test / lint
   commands, default branch, CI presence, existing CLAUDE.md, Docker, E2E runner.
   Gate: a draft `gate_cmd` that you ran once (record red or green).
2. Ask ONE decision card (in the user's language if known) with your pre-filled answers:
   `lang`, `authority.dev` (human or agent-behind-gates), `outward_actions`,
   `risky` areas and known `seams`, `max_open_batches`. Gate: answers recorded.
3. Write `.hstack/policy.md` from `../hstack/policy.example.md` with the answers.
   Create `.hstack/state/decisions/`. Gate: file parses as `key: value` lines.
4. Hooks (opt-in, show the diff first). Offer two packs ([what each does](../../docs/HOOKS.md)):
   **core** (every repo) and **unattended** (core + the three for runs where the human is
   away). Merge into `.claude/settings.json`, keep existing entries, and replace
   `<plugin>` with the absolute path of this plugin's folder. Core:
   ```json
   {"hooks": {
     "Stop": [{"hooks": [{"type": "command", "command": "<plugin>/hooks/green-gate.sh"}]}],
     "PreToolUse": [
       {"matcher": "Edit|Write|MultiEdit", "hooks": [
         {"type": "command", "command": "<plugin>/hooks/frozen-plan-guard.sh"}]},
       {"matcher": "Edit|Write|MultiEdit|Bash", "hooks": [
         {"type": "command", "command": "<plugin>/hooks/secret-guard.sh"},
         {"type": "command", "command": "<plugin>/hooks/test-integrity-guard.sh"}]},
       {"matcher": "Bash", "hooks": [
         {"type": "command", "command": "<plugin>/hooks/no-verify-guard.sh"},
         {"type": "command", "command": "<plugin>/hooks/no-filtered-test-output.sh"}]}
     ]}}
   ```
   Unattended adds:
   ```json
   {"hooks": {
     "PreToolUse": [{"matcher": "Bash", "hooks": [
       {"type": "command", "command": "<plugin>/hooks/destructive-guard.sh"}]}],
     "SubagentStop": [{"hooks": [{"type": "command", "command": "<plugin>/hooks/report-guard.sh"}]}],
     "PreCompact": [{"matcher": "manual|auto", "hooks": [
       {"type": "command", "command": "<plugin>/hooks/precompact-checkpoint.sh"}]}],
     "SessionStart": [{"matcher": "compact", "hooks": [
       {"type": "command", "command": "<plugin>/hooks/precompact-checkpoint.sh"}]}]
   }}
   ```
   Gate: human said yes to a pack; the file parses as JSON; one Bash payload piped into
   each new PreToolUse hook exits 0 (`echo '{"tool_name":"Bash","tool_input":{"command":"ls"}}' | <hook>`).
5. CLAUDE.md: if missing, start from `<plugin>/templates/CLAUDE.md` (under 200 lines).
   If present, add only a 3-line pointer: "This repo uses hstack. Policy:
   .hstack/policy.md. Start multi-file work with the hstack skill." Gate: no rule
   duplicated between CLAUDE.md and the policy.
6. If the base is red, say so and propose batch 0 (make it green) before anything else.
   Gate: reported.

## Output
`.hstack/policy.md`, `.hstack/state/`, hook entries (if accepted), CLAUDE.md pointer,
and a 5-line summary in `lang` of what was set and what is still red.

## Cost
Cheap: one pass of detection, one card.
