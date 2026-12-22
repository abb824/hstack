# Share a note for review

Share lets an `owner` send a note to a `reviewer`, the reviewer comment on it, and the owner
see that comment. It is the example of a cross-role round trip: each step is checked from
the other account's point of view.

## Sub-features

- `share-send` shares a note with a named reviewer.
- `share-inbox` shows the shared note in the reviewer's inbox, read-only.
- `share-comment` lets the reviewer add a comment.
- `share-notify` shows the owner an unread comment badge and the comment text.
- `share-revoke` removes the reviewer's access.

## How to get to it (user POV)

- Owner: open a note, choose `Share`, pick a reviewer.
- Reviewer: open `Shared with me` in the sidebar.
- Owner: the bell icon in the toolbar, or the note's `Comments` tab.

## Driving it with control-notes

Preconditions:

- Notes is healthy at `http://127.0.0.1:4173` and `control-notes doctor` passes.
- Seeded accounts by role: `owner` and `reviewer` (dev-only login, no password stored).
- The owner has a note titled `Quarterly plan`; nothing is shared yet.

- **Two sessions.** Start one browser context per role. Run
  `control-notes browser --as owner open /` and `control-notes browser --as reviewer open /`.
  Each shows its own account name in the header.
- **Owner shares.** Run `control-notes browser --as owner click --role link --name "Quarterly plan"`,
  then `click --role button --name "Share"`, then
  `select --role combobox --name "Reviewer" --value "reviewer"` and
  `click --role button --name "Send"`. A status `Shared with reviewer` appears.
- **Reviewer sees it.** Run `control-notes browser --as reviewer click --role link --name "Shared with me"`.
  The list contains `Quarterly plan`; the editor opens read-only (no `Save note` button).
- **Reviewer comments.** Run `control-notes browser --as reviewer fill --role textbox --name "Comment" --value "Add Q3 numbers"`
  and `click --role button --name "Post comment"`. The comment appears under the note.
- **Owner sees the comment.** Run `control-notes browser --as owner reload`. The bell shows `1`;
  the `Comments` tab lists `Add Q3 numbers` by `reviewer`.
- **Revoke.** Owner chooses `Share`, then `Remove reviewer`. The reviewer reloads
  `Shared with me`; `Quarterly plan` is gone and its direct link shows `No access`.
- **Proof.** Screenshot each session after each step:
  `control-notes browser --as <role> screenshot --path artifacts/share/<step>-<role>.png`.

## Gotchas

- Both sessions must stay signed in; signing out one role in a shared context signs out
  the other. Use separate contexts.
- The bell count updates on reload, not live. Reload before asserting.
- `No access` on the direct link is the real proof of revoke; an empty list alone is not.
- Remove the comment and the share during cleanup; keep the screenshots.
