---
when: A defect whose cause is not known yet, from a user, a tester, a log or a failing check.
---
# Bug fix
1. Reproduce on the real surface → `debug`. Gate: failure observed ("inconclusive" is not a repro).
2. Find the cause with runtime evidence → `debug`. Gate: mechanism confirmed, not guessed.
3. Write the failing check first when cheap → `debug`. Gate: it fails for the predicted reason.
4. Fix the family: search every site sharing the root cause → `debug` (`architect` if it crosses interfaces). Gate: search command recorded; after 2 failed fixes on one premise, test the premise first.
5. Review (mandatory if data, money or permissions) → `review`. Gate: no blocking finding.
6. Verify on the same surface, then PR with `templates/fix-pr-body.md` → `verify-change`, `open-pr`. Gate: the original repro passes.
