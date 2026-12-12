# ADR 0047: Saltbreak's outer stair gets treads over a ramp

- **Status:** proposed (the maintainer decides; recorded 2026-12-12)
- **Date:** 2026-12-12
- **Specs:** 019
- **Source:** the architecture review (finding 3, "toy stairs")

## Context
The outer stair on the Saltbreak causeway goes down to the Index's sea
door. It is four blocks of 2.4 m by 3.2 m, with tops at 3.4, 2.7, 2.0 and
1.3 m, and the sea door landing (top 0.6 m) under them. Each step is a
0.7 m drop. The blocks are slice blocks (`main._add_block`, w 0 to 8):
their mesh and their collision are one thing.

The hub's stairs had the same problem (0.42 m risers). They were fixed
with drawn treads of about 0.2 m over the hidden ramp that the player
already walked on (`HubBuilder.VISUAL_RISE`, #131). The causeway stair has
no ramp: the player walks on the flat top of each block.

Facts that bear on the choice:
- The player can jump up one step now (apex 10² / (2 × 22) = 2.3 m).
- The traversal bot walks from the stair's head (85.6, 3.4) down to the
  sea door (93.2, 0.6). A ramp does not break that walk.
- Treads drawn over the flat tops, without a ramp, would put the drawn
  stone up to 0.5 m above the player's feet: the player would walk
  through it.

## Options considered
1. **A ramp under drawn treads (recommended).** Replace the four blocks'
   collision with one solid wedge from the head to the landing, and draw
   about 14 treads of 0.2 m on it, as in the hub. The stair can then be
   walked up as well as down, without a jump.
2. **Drawn treads in front of each riser only.** Keep the four blocks.
   Draw three small steps at the foot of each 0.7 m riser, on the lower
   block. Collision does not change, but the player's feet go into the
   drawn steps for about 1 m at each riser.
3. **Leave it.** It reads as four terraces, not a stair.

## Decision
Not decided. Option 1 is recommended: it is the hub's tested method, and
the only gameplay change is that the stair no longer needs a jump to go
up.

## Consequences
- Option 1: the four "Outer stair" blocks leave `SaltbreakBuildings.FOOTED`
  (the wedge is solid to its base, so it needs no footing). The arches
  over the stair stay. Evidence: a smoke check of the riser height, the
  tide-stair traversal route, and before and after captures
  (`saltbreak_causeway`, the outer stair from the landing).
- Option 2 or 3: no route change.
