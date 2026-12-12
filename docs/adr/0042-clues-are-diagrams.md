# ADR 0042: In-world clues are diagrams; numbers go in the field log

- **Status:** accepted (decided by the maintainer 2026-12-11; built for the Index's cradles 2026-12-12)
- **Date:** 2026-12-11
- **Specs:** 013, 018 (GAD-7, FUL-4)
- **Source:** the agent-brief review (B4, question 4)

## Context
The Turning Gallery's clue is a floating Label3D over the rotor cradle.
It is about 8 px tall at 720p, it overlaps the HUD panel, and it states
the answer in grid units ("BRIDGE HANGS 5 SOUTH... Z TURNS EAST > FAR >
WEST > NEAR"). It looks like debug text, not like part of the keep, and
it removes the puzzle.

## Options considered
1. **Diagrams in the world; exact numbers in the field log (H).**
2. **Diagrams only;** no numbers anywhere.
3. **Keep text clues,** but make them legible and place them better.

## Decision
Option 1 (the maintainer's choice).
- A clue in the world is an object of the keep: an engraved plate, a
  chart, a mark on the floor. It shows a diagram, readable only up
  close. It has no floating text and no words that give the answer.
- Exact values (offsets, cycles) go in the field log, as a note that
  Alis writes when she reads the plate.

## Consequences
- The Turning Gallery's Label3D becomes an engraved plate on the
  cradle's plinth, and the cradle gets armillary dressing
  (`Props._add_armillary_sphere`).
- Other floating clue text is found and converted in the same way, one
  room per change.
- The traversal bots are not affected. A playtest question goes to
  HANDOFF: can players solve K then Z with the field log closed?

## Progress
- The Turning Gallery (2026-12-12): its cradle's floating Label3D is now an
  engraved plate on a lectern (`Gadgets._engrave_cradle_plate`): the chasm's
  edges, the pivot, the bridge where it hangs (south), a quarter arc, and
  in verdigris where the crossing wants it (east). No words. When she
  reaches the cradle, the exact values go to the field log
  (`Gadgets._read_cradle_plates`). `tests/demo_smoke.gd` (mutation: the
  floating text fails); `shots/contact_66_gallery_plate.jpg`. The cradle's
  rings already read as armillary dressing, so no sphere was added.
- Plates from data (2026-12-12): the first plate drew the bridge to the
  north (this game's +z is north). Each plate is now drawn from its
  cradle's numbers: the start offset (`GALLERY_START`, `FOLD_START`) and
  the solved offset (`GALLERY_WANT`, K then Z; `FOLD_WANT`, Z Z Z, which is
  also 2 far: a ring marks a w offset). The Fold cradle is engraved too.
  `tests/demo_smoke.gd`: each hang bar points where its block hangs, and
  each want is reachable by quarter turns (mutation: a mirrored bar fails
  both plates); `shots/contact_67_plates_from_data.jpg`. No floating clue
  text is left on the Index's cradles.
