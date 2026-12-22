---
when: Stopping mid-task, handing over, a cold start, or an unattended run.
---
# Pause and resume
1. Pause: finish or back out the atomic step, commit WIP on the branch, write the checkpoint → `checkpoint`. Gate: checkpoint reads back with next step and artifacts.
2. Resume: read state files and checkpoint before acting; verify inherited claims instead of redoing them → `checkpoint`. Gate: resume point named; nothing redone.
