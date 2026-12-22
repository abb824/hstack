# Project policy for hstack
# Copy to .hstack/policy.md and edit. Skills read these keys instead of guessing.
# Lines are `key: value`; lists use [a, b].

lang: en                       # language of everything a human reads (e.g. fr)
code_lang: en                  # code, commits, PR bodies
gate_cmd: npm run -s typecheck && npm test --silent && npm run -s lint
gate_cmd_fast: npm test --silent -- --changed   # what workers run between edits
base_branch: main              # or an integration branch per stage
max_open_batches: 3
max_agents_per_run: 12         # cost cap: subagents per run before a card
pr_draft_until_verified: true
pr_extra_sections: [How to test]

# Who may merge and deploy, per environment: human | agent-behind-gates
authority.dev: human
authority.staging: human
authority.prod: human

outward_actions: ask           # ask | [pr-comment, team-chat, ticket, e-mail]
                               # anything not allowed is drafted in <state_dir>/outbox/ for the human
tracker: ask                   # which work gets a ticket
models: inherit                # subagents use the session model; never silently smaller

risky: [data, money, permissions, schema, migrations, auth]
# a risky entry can pin paths to a review specialist, e.g. ["db/migrations/**: data-migration", "src/auth/**: security"]
seams: []                      # e.g. [status lifecycle, computed totals → reports]

state_dir: .hstack/state
decisions: .hstack/state/decisions/
