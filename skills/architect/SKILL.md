---
name: architect
description: 'Use before code when a change crosses a module boundary or touches schema, interfaces, permissions, concurrency, migrations or routing. Data shape first, two shapes, pick the one with single owners, then keep the sketch honest and record accepted deviations. Triggers: "design this", "what shape", "conçois l''architecture", "quel modèle de données".'
---

# Architect

Produces a saved sketch: types, signatures and module boundaries (no bodies), the
shape that was rejected and why, the canonical module for each seam, and a table of
accepted deviations. It exists because a wrong shape, once several workers have coded
against it, is paid for at every seam: one core rule re-implemented in many places with
different meanings, status writes spread over many files, each fix landing in one copy
only.

## When not to use
- The shape is local, clear and unlikely to grow: write the code.
- Ordering many batches → `plan-batches`. Explaining existing code → `understand`.
- A visual or interaction choice → prototype it and show it; it is not an architecture
  decision.

## Steps
1. **Trace what it touches.** List every module, table, interface, role, job and
   external input the change reads or writes. Delegate the reading to `understand`
   (one read-only subagent per area) and keep only the conclusions with file pointers.
   Gate: PASS when the list exists with a pointer per item.
2. **Data shape first.** Before any logic: the core types and structures, the main
   access paths, which values are stored and which are computed, where outside data is
   parsed (once, at the boundary), and who owns each piece of state. For every piece of
   shared state ask what happens if another actor writes it at the same time; if the
   answer is not "nothing", separate it. Checklist: `references/shape-checklist.md`.
   Gate: PASS when every piece of state has exactly one owner.
3. **Two shapes.** Sketch two genuinely different shapes (types, signatures, module
   boundaries; no bodies). For each, say what it deletes (branches, flags, invalid
   states), what callers must know, the migration cost, and the seams it creates.
   Gate: PASS when both are written. Mechanical work whose shape is already concrete
   skips this step and says so.
4. **Pick one.** Prefer the shape where each piece of state has one owner, each task
   has one way to do it, and callers need to know least. A reversible pick: decide and
   record it, no card. An irreversible one (data migration, public interface, the
   permission model, anything the scope ties down) goes to `scope-and-decisions` as a
   `blocking` card with your pick as the recommendation. Build competing
   implementations only when the lead asks for it on a contested one-way door.
   Gate: PASS when picked, or the card is written and the dependent batches are BLOCKED.
5. **Save the sketch** at `<state_dir>/sketches/<topic>.md` (format in the reference):
   chosen shape, rejected shape in three lines with the reason, one canonical module per
   seam plus the structural test or lint that forbids re-implementing it (planned as a
   batch), open questions. Briefs point to the sketch, never paste it.
   Gate: PASS when saved and referenced by every batch that implements it.
6. **Stay in the loop.** Before a batch closes or hands its contract to the next
   worker, compare its diff with the sketch. When the reviewer, the orchestrator or the
   lead accepts a deviation, update the sketch and add a row to its Deviations table:
   what changed, why, who accepted, date. Unaccepted deviations and open disagreements
   stay visible. Never edit the sketch to justify what was coded. If workarounds start
   repeating on the same shape, go back to step 2 and redesign instead of patching.
   Gate: PASS when sketch and code agree, or every gap is in the Deviations table.

## Output
- `<state_dir>/sketches/<topic>.md`: touched systems, chosen and rejected shapes,
  canonical modules per seam, Deviations table.
- Cards in `<decisions>/` for irreversible picks.
- In the reply: the pick in two sentences, what it deletes, and what still needs a card.

## Cost
Cheap when the touched area is familiar (inline). Medium with `understand` subagents
for unfamiliar areas. Heavier only if the lead asks for competing implementations.
