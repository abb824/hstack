# Kinds of outside inputs to trace

For each spec, ask of every value it reads, shows, stores or sends: "who produces this,
and is that someone outside this repo?" Check each kind below.

| Kind | Examples | Usual owner | How to verify it is there |
|---|---|---|---|
| Upstream service fields | a field another team's API or service must return; a new version of that service | the other team | call the endpoint in the target env, check the field is present and typed |
| Env variables and feature switches | a new variable, a switch that turns a feature on | whoever runs the environment | `scripts/env-diff.sh` across environments (names only) |
| Secrets and credentials | API keys, signing keys, service accounts (by name only) | whoever holds the vault | the name exists in the secret store of each env; never print the value |
| Scheduled jobs | imports, reminders, cleanups, report generation | whoever runs the scheduler | the job is registered per env, and its env has every variable its command uses |
| DNS and e-mail | sender domain, verified sender, reply-to, links in e-mails | domain owner | domain check passes; a test message reaches a test inbox |
| Third-party APIs | quotas, sandbox vs live keys, webhooks to register | account owner | sandbox call succeeds; webhook URL registered per env |
| Reference and seed data | lists, rates, catalogues maintained elsewhere | data owner | seed or import runs in the env; row counts match |
| Test accounts and roles | one account per role needed by scenarios | lead or env owner | sign-in works for each role in the env (accounts named by role, never credentials in files) |
| Fixtures from outside | sample documents, sandbox records provided by someone else | provider | fixture IDs exist in the catalog (generated fixtures preferred) |
| Answers from people | a rule only the client or a domain expert can state | lead | the answer is recorded with date and words in a decision card |
| Other teams' releases | a migration, version or contract another team ships | the other team | version visible in the target env |
| Legal, licence, content | approved texts, licences, translations from outside | lead | file or approval present |

## Row rules
- One row per input, not per spec: list every spec or batch that needs it.
- Owner is a role or a team. "TBD", "someone" and empty are not owners.
- A stand-in (mock, sandbox, placeholder text) is allowed only when a card accepted it;
  the row stays open and names the stand-in, so it cannot ship to production unnoticed.
- Never write values of secrets, personal data or customer data in the register.

## Fallbacks that hide missing inputs (search for these)
- a neutral status shown while waiting for data that has no owner;
- default values or empty lists returned when a field is missing;
- `catch` blocks that swallow an upstream error and return empty;
- a feature switch that silently defaults to off when its variable is absent;
- "coming soon" or empty states covering a missing integration.
Each is fine only when it names its register row and someone sees it.
