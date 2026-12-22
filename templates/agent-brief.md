<!-- Fill one per unit. Under 3,000 characters, no pasted history: pointers only
     (files, line ranges, SHAs, scope IDs). The agent has no other context. -->
Agent: <hstack-worker | hstack-reviewer | hstack-verifier | hstack-reader>
Goal: <one sentence, the outcome, not the steps>
Task: <the single unit of work>
Brief extract: <state_dir>/runs/<run>/<batch>-brief.md (batch + Global Constraints; read it first)
Scope: owned files/folders: … · scope IDs: … · out of scope: …
Neighbors: <unit → files it owns → interfaces it produces (exact names)>, or none.
  Do not assume they have finished; do not edit their files.
Base: <branch> at <start SHA>, in your own worktree.
Read first: <2 to 5 file pointers, never pasted content>
Tests covering your files: <exact test files and the command to run them>
Never: stash, checkout or commit outside your worktree; merge; deploy; touch credentials or prod.
Gates before you report done: <gate command> green; How-to-test written.
Report file: <absolute path>/<state_dir>/runs/<run>/<batch>-report.md (fix rounds append)
Return: only the STATUS block of your agent definition. No file dumps.
