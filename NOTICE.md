# NOTICE

hstack is released under the MIT license ([LICENSE](LICENSE)). Parts of it are derived
from MIT-licensed upstream work. Their copyright notices and licenses are kept in
[`licenses/`](licenses/).

| Upstream | Copyright | License | Used for |
|---|---|---|---|
| [pstack](https://github.com/cursor/plugins/tree/main/pstack) | (c) 2026 Lauren Tan | MIT, [licenses/LICENSE-pstack](licenses/LICENSE-pstack) | the router's playbook and subagent model, principles, `blast-radius`, `debug`, `architect`, `understand`, `fan-out`, `verify-change`, `lessons-to-checks`, `catch-up`, `checkpoint` (incl. `resume.mjs`, `log.sh`), `write-clearly`, `verify-app` (incl. `references/feature-map-example/`), `land` (`references/merge-safety.md`), `babysit-pr` (`references/comment-triage.md`), `skills/hstack/scripts/check-playbooks.mjs` |
| [pstack-claude](https://github.com/michael-denyer/pstack-claude) (Claude Code port) | (c) 2026 Michael Denyer | MIT, same file | Claude Code tool names and adaptations in the above |
| [cursor-team-kit](https://github.com/cursor/plugins/tree/main/cursor-team-kit) | (c) 2026 Cursor | MIT, [licenses/LICENSE-cursor-team-kit](licenses/LICENSE-cursor-team-kit) | `review` (cleanup pass), `open-pr`, `babysit-pr` (CI and conflict handling) |
| [thermos](https://github.com/cursor/plugins/tree/main/thermos) | (c) 2026 Cursor | MIT, [licenses/LICENSE-thermos](licenses/LICENSE-thermos) | `review` tiers 2 and 3 |

## Short passages and ideas from other MIT projects

The market study behind hstack ([docs/RESEARCH.md](docs/RESEARCH.md)) read these projects.
hstack re-implements their ideas in its own words; where a short passage follows the
source closely, it is listed here and the upstream license is kept in `licenses/`.

| Upstream | Copyright | License | Where in hstack |
|---|---|---|---|
| [superpowers](https://github.com/obra/superpowers) | (c) 2025 Jesse Vincent | MIT, [licenses/LICENSE-superpowers](licenses/LICENSE-superpowers) | `review/references/triage.md` (fix-loop and final-review rules, "a silent discard is forbidden"), `plan-batches/references/plan-file.md` (plan-length rule), task-brief / review-package ideas in `fan-out` |
| [gstack](https://github.com/garrytan/gstack) | (c) 2026 Garry Tan | MIT, [licenses/LICENSE-gstack](licenses/LICENSE-gstack) | structure of `review/references/specialists/*`, state-machines matrix, several security items; destructive-command guard idea; decision classes and approvals record in `scope-and-decisions` |
| [BMAD-METHOD](https://github.com/bmad-code-org/BMAD-METHOD) | (c) 2025 BMad Code, LLC | MIT, [licenses/LICENSE-BMAD-METHOD](licenses/LICENSE-BMAD-METHOD) (its trademark notice applies; hstack does not use the name for any of its parts) | `review/references/lenses/{verification-gap,intent-alignment}.md`, false / maybe-false triage definitions, tracer-bullet wording in `plan-batches/references/cutting.md` |
| [spec-kit](https://github.com/github/spec-kit) | (c) GitHub, Inc. | MIT, [licenses/LICENSE-spec-kit](licenses/LICENSE-spec-kit) | `converge` ("completion claims are not evidence"), clarify protocol and coverage check ideas |

Ideas only, no text copied: anthropics/skills skill-creator (Apache-2.0) and
wshobson/agents (MIT) for `evals/`; humanlayer (Apache-2.0) for blind research,
test-output filtering guard and clarify-by-exploring.

Everything else (the pipeline, `scope-and-decisions`, `acceptance-scenarios`,
`dependency-register`, `deploy-check`, `release-readiness`, `qa-triage`, `init`, hooks,
scripts, templates) is original to hstack, distilled from running an agent-built
production project.
