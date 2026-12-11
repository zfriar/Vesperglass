# ADR 0025: Alis enters through the clerestory roof, not a door

- **Status:** accepted (built; the maintainer can change it)
- **Date:** 2026-12-04 (recorded 2026-12-10)
- **Specs:** 012 (STO-4), 014 (the world's slice)

## Context
The Keep must be barred to anyone who walks in three dimensions: that is the
reason the client needs Alis. A door that any thief can open breaks this.
The story and level pass (spec 012) had to show, in the first minute, why
she is the only one who can get in.

## Decision
The client's skiff and a line put Alis on the clerestory roof. The stair door
is barred. The tide-glass pane is her way in: she shifts in w and falls
through it into the gallery. The pieces are built in `_dress_entrance`
(`levels/hub_builder.gd`).

## Consequences
- The first action of the game is a shift, so the 4D idea is taught by the
  entrance itself.
- A fall from the roof before the first shift is a restart case (see ADR
  0031, the hub's restart point).
- To change the entrance, change `_dress_entrance`; the Prologue's bot route
  starts on the roof and proves it.
