# Reply shapes

All human-facing text is written in the policy `lang`. The examples below are in English
for the shape only.

## Standard catch-up

```
Two calls wait on you: the staging promotion and one data question.

What changed
- The export now includes last month's records. Done, tests pass.
- The import fix is on the dev environment. Waiting for the tester's re-run.
- Password reset: not checked yet, the test inbox is still missing.

To decide (reply "1A 2B")
1. Promote release 14 to staging? Pick: A.
   A. Yes, tonight. Demo played, all 6 journeys fine, no missing setting.
   B. Wait for the import re-run. Costs one day.
   Risk: low; rollback tested.
2. Old records with no owner: hide them or show them as "unassigned"? Pick: B.
   A. Hide. Simpler, but 40 records vanish from the report.
   B. Show as unassigned. Nothing disappears; one more filter.
   Risk: A loses visibility on real data.

Next without you: finish the password-reset check once the test inbox exists.
```

## One call covering many items

```
3. Merge these three fixes into the dev environment? Pick: yes, in this order.
   - Fix 1, date filter (riskiest): changes which records appear. Reviewed, tests pass.
     Risk: medium, touches the report query.
   - Fix 2, button label: wording only. Risk: low.
   - Fix 3, empty state: new message when there are no records. Risk: low.
```

## Nothing waits

```
Nothing waits on you.
- The three fixes are on the dev environment and the tester passed them.
Next: start batch 15 tomorrow morning.
```

## Period summary ("what got done this week")

```
Mon 5 to Fri 9 January.
- Records can now be exported with their history.
- Imports no longer stop on an empty line.
- The admin screen hides accounts the user may not see.
Nothing waits on you.
```

Rules:
- Describe what a change does, never why you guess it was made.
- Leave out formatting, renames and other changes nobody would notice.
- A visible change gets a screenshot link from the evidence; never describe a screen you
  did not capture.
- A diagram only when it explains how things connect (at most six boxes); never a picture
  of a status list.
