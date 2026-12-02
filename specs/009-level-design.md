# 009 Level design: a Keep worth breaking into

**Status of the slice (2026-12-01, maintainer review):** the architecture is
bland. Routes are straight lines (the Prologue runs east along `x`, the Orrery
Wing north along `z`), nothing opens up as you progress, and the place does not
feel like Vesperglass Keep. M1 proved the slice works; this spec is about
making it worth playing. It feeds milestones M2 (Arrival) and M3 (4D-native
feel) in [000](000-vision.md). Run the `grill-me` skill on the plan before building.

## What is wrong today

- One corridor per chapter: gallery -> vault -> Bell's Throat -> fold, then a
  separate straight wing. No loops, no choices, no return to a changed place.
- No progression: nothing learned or found later reopens or reframes an earlier
  space. The calibration jump is the only skill check.
- No sense of place: rooms are boxes with trim; there are few landmarks seen from
  afar, no vertical layering, and no hint of the Keep as a working building
  (cartographers' halls, tide machinery, living quarters, the bell).
- The HUD covers about a third of the frame (two dense panels and a 5-line
  opening notice), which works against immersion (see M2).

## Requirements

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| LD-1 | Each chapter's walkable space is a graph with loops, not a line: at least two cycles, and at least one point with three or more exits. | `tools/route_graph.gd` (rooms and connections extracted from blocks and doors) | proposed |
| LD-2 | Progression reopens space: every chapter has a shortcut or gate opened from the far side, and at least one earlier room changes meaning once a later 4D idea is learned (for example, a ghost bridge you could not read becomes your way back). | traversal bot routes before/after the unlock | proposed |
| LD-3 | Landmarks orient the player: the Bell tower, the Orrery dome and the extraction fold are each visible from at least three rooms, and every room shows at least one of them through a window or opening. | capture viewpoints + visibility rays | proposed |
| LD-4 | The Keep reads as a real building with history: each room has a fiction purpose (chart hall, tide-engine gallery, bell loft, archive, quarters) with props that say so, built from the mood-board palette (saltstone, slate, worn brass, jewel glass, warm lantern pools, teal ghosts). | review against `assets/moodboard.png` and `ART_DIRECTION.md`; contact sheets | proposed |
| LD-5 | Verticality: every chapter uses at least three floor heights, and at least one 4D puzzle uses height (a slice that is a floor in one `w` and a ceiling in another). | geometry audit | proposed |
| LD-6 | 4D ideas are taught in space, not text: each new idea (slice, drift, shear, hypersphere, rotation, projection) is introduced in a safe room where failing costs nothing, then tested, then combined. | playtest notes; first-shift-within-60-s bot | proposed |
| LD-7 | Every new route stays proven completable and trap-free by the traversal bots (TRV-1..8 extended to new routes). | `tests/traversal_test.gd` | proposed |
| LD-8 | The opening reaches a first player-made shift within 60 s, with no text block over two lines before it; the control list is on demand, not permanent. | bot + capture | proposed |

## Approach

1. **Paper first.** Draw each chapter as a room graph (nodes = rooms, edges =
   doors/jumps/slices with their `w` bands) in this spec, grill it, then build.
2. **Data, not code.** Move level layout out of `main.gd` builders into data
   (room list + connections), so the graph tool, the bots and the builder share
   one source of truth.
3. **Rebuild the Prologue as a hub.** A central chart hall under the Bell with
   the gallery, vault, Orrery Wing and bell loft around it, linked by loops and
   one-way shortcuts, instead of a line.
