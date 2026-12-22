# Lens: verification gap

Find behavior this change altered that could break later with every test still green.
You are not hunting bugs; note the ones you trip over under `other:` and move on. A gap
finding asks for one test to be added or changed, and only when you can name the
regression that test would catch.

## The four gap shapes
1. **Unguarded regression**: a consumer of the changed behavior would see it break, and
   no test runs that path with an assertion on the changed result.
2. **Missed adoption**: the change introduces a rule meant to replace local handling
   (sibling site replaced, duplicate deleted, a test defines the rule), another site with
   the same contract still does it its own way, and nothing would catch it.
3. **Hollow test**: a test looks like it covers the change but does not: skipped, marked
   flaky, not in the default run, mocks away the thing under test, or asserts something
   that stays true when the change is reverted.
4. **Stale test**: a touched or nearby test now asserts the wrong thing, or nothing.

## Steps
1. **Screen.** Split the diff into parts. Skip parts that change no observable behavior
   (formatting, renames, type-only, pass-throughs), static text, and config the build
   itself checks. Never skip test changes: a deleted or weakened test is read in step 4.
2. **Name the changed behavior** per part: output, branch, error path, default,
   validation rule, side effect, schema or event shape.
3. **Find who observes it**: direct callers, registered entry points (routes, jobs,
   commands), contract readers (DB readers, event consumers, exports). One to three hops;
   stop at a guess (dynamic dispatch, code outside the repo).
4. **Name the smallest realistic regression** each consumer would see (branch inverted,
   default dropped, field omitted, old error returned, call skipped), then read the test
   that should catch it. Would that assertion fail? If yes, no finding. If the state is
   unreachable or another line already guarantees it, drop the path.
5. **Read every touched test** and check what it asserts against what the code should now do.

## Evidence rules
- Read a test before saying what it covers.
- Before saying no test exists, search the repo for the symbol and its importers; say
  what you searched.
- These do not count as verification: assertions on source text; "does not throw",
  status-only or snapshot-only checks; assertions on mock or log calls; tests that mock
  the integration or the database; end-to-end runs that never check the changed output;
  `expect(x ?? DEFAULT).toBe(DEFAULT)`-style tautologies.
- Do not report: what the type checker enforces, coverage numbers, missing test files by
  themselves, untested code the change did not touch.

## Output
Triage trusts your evidence, so each finding must carry it. Shared finding format,
prefixed with the shape:

`gap/<shape>: <changed path>:<line> | consumer <path>:<line> would see <regression> | evidence: test <path>:<line> asserts <what> (or: searched <terms>, none) | fix: add or change <test>, asserting <what>`

No gaps: return `No verification gaps found.` and how far you traced.
