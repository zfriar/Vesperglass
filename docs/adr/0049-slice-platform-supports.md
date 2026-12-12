# ADR 0049: A floating slice platform hangs from chains or sits on a corbel, in its own w band

- **Status:** proposed (the maintainer decides; recorded 2026-12-12)
- **Date:** 2026-12-12
- **Specs:** 019
- **Source:** the architecture review, finding 9 ("slice platforms read as
  abstract slabs, not structures")

## Context
Many slice-dependent blocks float with no support: 20 of 48 in the
Prologue, 15 of 25 in Level One, 16 of 42 in Level Two and 3 of 30 in Level
Three. Most of them are bare slabs with ghost outlines. The good cases show
the alternative: the Parallax step piers, the swinging bells, the enamel
baffle and the lock frames. Each of them is a built thing that exists in
some slices, which is what the mood board asks for.

The review's fix: a helper next to `main._add_block` gives a floating slice
platform a support in the same w band, so the support and the slab come and
go together.

Facts that bear on the choice:
- A support that is always visible, under a slab that phases out, would
  hold up nothing. That breaks the 4D fiction. So the support is in the
  slab's band (all options below assume this).
- Many of these slabs are shift puzzles: she stands under or beside one
  in another slice. A pier to the floor stands where she walks, so it must
  be solid. It can then block a route, or it can give a foothold that a
  puzzle does not expect. Chains go up into the vault, and corbels go into
  a wall. Both stay out of the routes.
- A visual-only support that she can walk through would be a phantom, the
  same unfairness as a roof that looks like cover but is not (ADR 0048).
- LD-7 already lets slice-dependent geometry stand in doorways, so supports
  under a `SliceBlock` do not trip it.

## Options
1. **Chains or corbels only, visual, in the slab's band.** The helper picks
   a corbel when a wall is within 1.5 m of the slab's edge; otherwise four
   chains to the ceiling above (`Fittings.ceiling_above`). No piers. Routes
   do not change, and the traversal suite proves it.
2. **Also piers, solid, where the space under the slab is not a route.**
   This looks the most built, but each pier needs its own check against
   the routes, in four levels.
3. **Leave the slabs abstract.** The ghost outline is the look of a slice
   object. Fix only the worst cases by hand.

## Recommendation
Option 1. It answers the review with no change to any route, and one
helper covers all four levels. Piers (option 2) can follow one level at a
time, where a level pass shows the space under a slab is dead.

## Evidence (when built)
- A count per level of slice platforms with no support, no corbel and no
  chain (it must go to 0, or a listed exception).
- The traversal suite unchanged.
- A contact sheet of one shift puzzle per level.
