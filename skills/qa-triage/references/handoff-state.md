# Agent-to-agent handoff: stateful tasks, not chat

The orchestrator and the QA agent hand batches back and forth. Run that as a small state
machine in files (or a tiny state service), never as a conversation in the human's chat.
Polling is slow (each round trip waits for the next poll), and bot-to-bot messages in
chat tools often do not wake the receiver.

## Batch card fields

The QA handoff lives in the `handoff` object of the batch card that plan-batches
creates (`<state_dir>/batches/<batch>.json`, fields in
`plan-batches/references/plan-file.md`). The card's `status`, `sha`, `qa_verdict` and
`round` stay the source of truth; `handoff` only tracks who holds the ball:

```json
"handoff": {
  "pr": 123,
  "sha": "<deployed sha>",
  "thread": "<link to the task's thread, if any>",
  "owner": "orchestrator | qa",
  "state": "orchestrator_working",
  "updated_at": "2026-01-01T10:00:00Z",
  "retries": 0,
  "last_payload": "<pointer to the last message or verdict file>",
  "last_error": null,
  "failures": [
    { "id": "S-03", "tag": "plan", "evidence": "<path or link>", "owner": "orchestrator", "next": "…" }
  ]
}
```

## States

`orchestrator_working` → `ready_for_qa` → `qa_running` → `qa_failed` | `done`
`needs_answer` (one side waits on the other for a fact)
Final: `done`, `blocked`, `needs_human`.

- `round` increments each time the batch goes back to QA.
- `retries` resets on every round or owner change.
- Round 3 failing on the same batch → `needs_human` and a blocking decision card.

## Waking each other

- Each transition fires a webhook (or writes a file a listener watches) that wakes the new
  owner. Do not rely on the other side polling.
- Watchdog every ~10 minutes: a non-final card with no `updated_at` change for ~25 minutes
  gets its owner re-pinged; after 2 re-pings it becomes `blocked` and the human is told
  through `catch-up` (this is a decision point, so a push is allowed).
- During a long run the QA agent sends a `running` status at least every 10 minutes.
- The orchestrator must not go idle while it owns a card and no listener is armed. A Stop
  hook can enforce this: if `owner == orchestrator` on any non-final card and no listener
  is running, block once and say "re-arm the listener or transition the card".
- On every wake, re-read the card and the last payload before acting. Never act from the
  agent's own memory of the batch.

## Message format

First line: `[<task> · <state>] <one-sentence summary>`. Then:
1. the ask,
2. what you expect back and by when,
3. where to read context (card path, PR, plan, fixture IDs).

```
[batch-12 · ready_for_qa] Round 3: two fixes deployed, re-run S-03 and S-05 only.
Ask: replay S-03, S-05 and S-06 (depends on S-05) on sha 1a2b3c4.
Expect: one verdict per test, then a batch verdict, within the hour.
Context: .hstack/state/batches/batch-12.json · PR #123 · plan qa/batch-12.json · fixtures FX-03, FX-07
```

Never put secrets, real e-mail addresses or customer values in a message or webhook. Name
accounts by role ("editor account", "admin account").

At the start of any phase longer than 10 minutes, post one status line saying what runs
and when the next message comes. Silence looks like a stall to both sides.
