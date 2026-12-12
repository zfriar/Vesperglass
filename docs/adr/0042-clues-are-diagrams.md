# ADR 0042: In-world clues are diagrams; numbers go in the field log

- **Status:** accepted (decided by the maintainer 2026-12-11; not built yet)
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
