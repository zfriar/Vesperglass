# ADR 0041: The Chart Hall floor sits third in the hierarchy

- **Status:** accepted (decided by the maintainer 2026-12-11; not built yet)
- **Date:** 2026-12-11
- **Specs:** 011 (ATM-11b, ATM-11c)
- **Source:** the agent-brief review (section 4, question 3)

## Context
ART_DIRECTION.md orders what the eye must find: navigation landmarks
first, interactables second, decoration third. The review found that the
Chart Hall's mosaic is the loudest surface in the room, and that the
compass rose does not read from the balcony. The floor takes the eye
from the warden, the doors and the chart table.

## Options considered
1. **Dim the mosaic and compass:** lower saturation and value in the
   generators. Keep the stones, the layout and the shader decay.
2. **Keep them bright:** the floor is the room's feature.

## Decision
Option 1 (the maintainer's choice). `make_mosaic` and `make_compass` in
`tools/gen_textures.py` lower saturation and value until the floor is
below the warden's lantern, the doors and the chart table in contrast.
The compass must still read as a shape from the hall floor.

## Consequences
- A value check against the mood board: the floor's median luma is less
  than the chart table's and the doorways' in `hub_hall` and
  `hub_compass` (`tools/shot_stats.py`).
- Before and after contact sheets with the mood board.
- ADR 0038's decay is not changed.
