# Maintain pass

A feature map rots the moment the app changes. The unit of rigor is the feature: every
feature file gets source coverage and live coverage, without testing every sentence.

## Outcomes (say which)
- `clean`: every feature covered from source and live; nothing to change. No branch, no PR.
- `changed`: one PR of proven corrections to the map, the skill or its harness.
- `blocked`: coverage could not finish, or a proven fix could not ship safely. Say exactly why.

## Edit scope
Only the verify skill's folder: `SKILL.md`, `features/`, its helper scripts. Never product
code. Behavior the map describes that the app no longer has is either drift (fix the map)
or a regression (report it as a product gap).

## Pass
0. **Locate the target.** The project skill with Launch/Drive sections and a feature map
   (`.claude/skills/verify/`). Several candidates: one decision card. None: run the create
   steps instead of inventing a target.
1. **Index hygiene.** Read `features/README.md`, list the sibling files, fix missing, extra,
   duplicate or dead entries.
2. **Source wave.** One read-only subagent per feature file, launched together. Each
   returns: feature summary / source entry points / likely drift with citations, or none /
   one live recipe. They never drive the app and never edit files. One more subagent reads
   `git log --since=<last maintain> --stat` for new user-facing surfaces; it must cite a
   concrete source path to call one missing.
3. **Reconcile.** Every feature file has a summary. Merge overlapping recipes into as few
   app states as practical. Spot-check cited drift; do not re-prove clean claims.
4. **Live pass.** Required even when the source looks clean. The coordinator alone drives,
   following the skill's own launch model (one long-lived instance driven serially for
   servers and UIs; a fresh isolated session per drive for short-lived CLIs). Every feature
   at least once. Three invariants the whole pass:
   - never drive an instance you have not doctored since it last surprised you: doctor
     before the first drive, after every failed drive, and on each fresh session;
   - evidence captured so far survives every cleanup, checked at its path, not assumed;
   - nothing a drive started outlives its usefulness: clean failed-attempt residue (for a
     shared instance, clean the residue, not the instance).
   A doctor failure caused by drift in the skill is drift: fix it and retry once, restarting
   only what the fix invalidated, before calling the pass `blocked`. A feature that cannot
   be reached is `unreachable` only with the concrete prerequisite (account, role, state,
   OS) and the route tried; if the map omits that prerequisite, that is drift too.
5. **Triage.** Wrong or missing user-facing description: fix the map. Working behavior the
   harness cannot drive: fix the harness (executable, invocation documented), then drive it
   again live before it ships. Broken app behavior: product gap, recorded for the
   orchestrator, kept out of this PR.
6. **Ship or stop.** `changed`: re-read every changed file, open one PR through `open-pr`.
   `clean` or `blocked`: no PR; report the outcome and coverage honestly.

Keep short run notes (features covered, unreachable prerequisites, drift, outcome) in a
scratch location. Do not commit them.
