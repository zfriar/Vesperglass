# ADR 0040: Off-slice ghosts are one teal family

- **Status:** accepted (decided by the maintainer 2026-12-11; built 2026-12-11)
- **Date:** 2026-12-11
- **Specs:** 011 (ART direction), 014 (cue colors)
- **Source:** the agent-brief review (B3, question 2)

## Context
The Seamfinder shows blocks in other slices as ghosts. The comment in
`slice_block.gd` says that ghosts are teal. In the code,
`_ghost_base_color` is the block's own albedo at alpha 0.16. Thus wood
and brass ghosts are amber, oxblood ghosts are pink, stone ghosts are
lilac, and glass ghosts are teal.

Amber is also `SPOOL_TINT` (#f1c987), the Echo Spool's mark. In the
review captures, an amber ghost in the Ward belfry looked like a spooled
block when the Spool was not set. Lilac wireframes in the gallery pit
looked like editor gizmos. The Lamplighter's teal ghost, the one ghost
in the correct color, was the clearest 4D cue in the game.

## Options considered
1. **One teal family for all ghosts,** with a small hint of the
   material. Amber stays for the Spool and pale aqua for the Prism.
2. **Keep material colors,** and give the Spool a new hue.

## Decision
Option 1 (the maintainer's choice).
- Ghost base color: tidal glass #317b82, edges lifted, with at most a
  15% mix of the block's material color.
- Amber is used only for the Echo Spool. Pale aqua is used only for the
  Prism.

## Consequences
- The ghost's color tells its state (out of slice), not its material.
  Its shape still tells what it is.
- `_test_cue_colors` is extended: every base ghost must be in the teal
  family and at a clear distance from `SPOOL_TINT` and the Prism tint.
  A mutation (the old albedo ghost) must make it fail.
- Before and after captures: the Ward belfry, the Unwritten Approach,
  the gallery pit and the partition.
- As built: `SliceBlock.ghost_color` (constants `GHOST_TEAL`,
  `GHOST_MATERIAL_HINT` 0.15, `GHOST_FILL_ALPHA` 0.16). The ghost shader
  already lifts the edges (1.7 times the fill). Spec 020 SHIP-8b lists the
  evidence.
