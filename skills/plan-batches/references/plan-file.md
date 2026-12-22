# Plan file and batch cards

The batch card is the worker's brief. A worker sees only its own card, its plan
section, the Global Constraints and its frozen scenarios. So the card carries every
decision the worker cannot make alone: which files, which names and signatures, which
test proves it, which command says it passed. It does not carry code bodies: a plan
longer than the code it describes has written the code instead.

## Batch card: `<state_dir>/batches/<id>.json`
```json
{
  "id": "B-03",
  "title": "Manager approves a request (end to end)",
  "goal": "A manager approves a pending request and its author sees it approved.",
  "stage": "S1",
  "pilot": false,
  "tracer": false,
  "scope_ids": ["P-04"],
  "depends_on": ["B-01", "R-02"],
  "owned": ["src/requests/approve/**", "e2e/approve.spec.ts"],
  "files": {
    "create": ["src/requests/approve/approve.ts"],
    "modify": ["src/requests/approve/routes.ts"],
    "test": ["src/requests/approve/approve.test.ts", "e2e/approve.spec.ts"]
  },
  "interfaces": {
    "consumes": [
      "requireRole(user: User, role: Role) -> void",
      "existing: findRequest(id: RequestId) -> Request | null"
    ],
    "produces": [
      "approveRequest(id: RequestId, by: UserId) -> Request",
      "POST /api/requests/{id}/approve -> 200 Request | 403 | 409"
    ]
  },
  "scenarios": "<state_dir>/acceptance/B-03/",
  "gate": { "cmd": "npm test -- approve", "expect": "Tests: 0 failed" },
  "migrations": "0042-0043",
  "seams": ["request status lifecycle"],
  "risk_tags": ["permissions"],
  "risk": "at-risk",
  "out_of_scope": ["e-mail notification (B-05)"],
  "status": "planned",
  "sha": null,
  "qa_verdict": null,
  "round": 0
}
```
- `goal`: ONE user-facing goal, one line. Two goals that could ship as separate PRs are
  two batches. "Validate and show errors" is one goal; "add export and refactor auth" is two.
- `files`: exact paths. `create` / `modify` / `test`, each inside `owned`.
- `interfaces`: exact signatures (name, parameters, return or response). `consumes`
  names what earlier batches produce, copied character for character; prefix
  `existing:` for what is already on the base, `contract:` to build in parallel against
  the signature of a batch you do not depend on (that batch lands first). The checker
  matches names and signatures across cards: a renamed function between two cards is a
  FAIL here, not a bug in QA.
- `scenarios`: the acceptance pointer (the frozen folder). A convergence batch points to
  the folder of the batch whose scenario it completes.
- `gate`: the command the worker runs and the output that means PASS.
- `tracer`: true for the first batch of a story split over 3 or more batches.
- `depends_on` may name batches (`B-xx`) and dependency-register rows (`R-xx`).
- `status` moves `planned → building → in_review → verified → deployed → qa_passed`, or
  `blocked` / `needs_human`. Other skills update `sha`, `qa_verdict` and `round`.

## `<state_dir>/plan.md`
```
# Plan: <topic>
Go: <pending | date + the lead's words>

## What changes
Three lines, in plain words.

## Global Constraints
- <copied verbatim from scope.md: limits, version floors, naming, language, rules every batch obeys> (P-01)

## Review Focus
- <input or condition the scope implies but no scenario tests> → <what a reasonable user expects> · test added to B-03
(at most 5, most likely first; or "none found: <why>")

## Order (computed by check-plan.py)
S1: B-00 (base fix) → B-01 (roles) → B-02 (pilot, tracer) → B-03, B-04
Pilot: B-02. Fan-out starts after its QA verdict.

## Pre-flight conflicts (printed by check-plan.py)
| Batches | Shared | Decision |
|---|---|---|
| B-01 / B-03 | interface requireRole | sequential (B-01 → B-03) |
| B-03 / B-04 | interface approveRequest | parallel (contract; land B-03 first) |

## Batches
### B-03 Manager approves a request  [at-risk: permissions, status lifecycle]
- builds: the one change, in one sentence
- you will see: what a user sees when it works
- verified by: scenarios S-01..S-05, gate, blast-radius (at-risk)

## Waiting on
- D-014 (blocking) → B-07
- R-02 (upstream field) → B-03

## Still unproven
- What the plan assumes but nobody has checked yet.
```
- Global Constraints: each line is found verbatim in `scope.md` (a trailing `(P-01)` is
  allowed). Every batch's requirements implicitly include them.
- Review Focus: the scope is a vision, not a list of every input the software will meet;
  its silence on an input is not permission to break on it. Write the five most likely
  to hurt a user, then add each one's test to the batch that owns the code.

## `scripts/check-plan.py`
```
python3 scripts/check-plan.py <state_dir>/batches [--plan plan.md] [--scope scope.md] \
  [--max-open N] [--max-brief-tokens 1600]
```
Prints the order per stage and the pre-flight conflict table (paste it into plan.md),
then `plan: PASS` or the list of FAILs (see the script header for every rule). The brief
size is estimated as (card + plan section) characters / 4.
