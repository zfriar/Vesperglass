# ADR 0014: Gloved hands from the fittings' tools, with a leather PBR set

- **Status:** accepted
- **Date:** 2026-12-03
- **Specs:** ATM-12 (specs/011-atmosphere.md)

## Context
The maintainer found the first-person hands "off". They were 30
primitives in all. Each arm had a capsule forearm, two brass cylinder rings, a squashed
sphere for a palm, and two capsules per finger and thumb, all a flat untextured brown. The
forearms pointed almost straight into the screen, so the back of each hand was
foreshortened to nothing and the palm sphere read as a blob. The board's Sera
wears a dark coat and worn leather gloves, with the Seamfinder on her wrist.

## Decision
`levels/hands.gd` builds each arm with the fittings' lathe and sweep
([ADR 0013](0013-procedural-ornate-fittings.md)) as one merged, indexed mesh:

- **A coat sleeve** (a swept tube) with a turned-back cuff and two brass
  buttons, in the leather maps tinted near-black: oilcloth.
- **A glove:** a flared gauntlet (lathe) tucked 10 mm into the cuff, so there
  is no gap to see through. The back of the hand is a flattened, capped sweep,
  32 mm thick. Each finger is three tapering phalanges on one swept path,
  rising flush from under the palm's edge, in a relaxed curl that tightens
  toward the little finger. A brass rivet stands proud over each knuckle. The
  thumb tucks along and under the index finger.
- **The Seamfinder** on the left gauntlet: a brass bezel with four screws and
  a cog, round a teal lens lit as glass (a sharp highlight and a rim over its
  own glow), on a 24 mm watch-style band that runs under the bezel, fitted to
  the gauntlet's radius.
- **The pose** (`Hands.pose`): forearms come in from the lower corners with
  the backs of the hands turned up toward the eye. That one change did more
  for legibility than any detail.

The sweep gained three options for this: `squash` (an elliptical section),
`up` (to orient that section) and `caps` (a shallow dome on each open end).

`tools/gen_textures.py` gains a **leather** PBR set: a fine pebbled grain
about 1 mm across, thin flex creases where a stretched noise crosses its median
(lines, not blotches), and small scuffs worn to the paler hide. It is dark and
oiled: satin on the grain tops, matt in the creases. The materials map it
triplanar in the view model's space (camera axes, not the arm's own), so it
does not swim as the view bobs. The grain's nearest-point search is a periodic
k-d tree (`nearest_point_distance`), tested against the reference Voronoi.

## Consequences
- **Tested:** `tests/unit_test.gd` runs both arms through the same mesh check
  as the fittings (now a shared `_check_mesh`: no triangle against its
  normals, indexed, under budget) and the parts each arm should have. A
  cap-winding mutation fails it.
  - The anatomy is checked from landmarks that `Hands.arm` records. The index
    finger and thumb are on the inner side of a true mirror pair, the thumb
    tucks rather than sticking out, the fingers curl to the palm, and the
    rivets stand proud of the leather.
  - Mutations of each (a reversed curl, buried rivets, the old sideways thumb)
    fail.
  - `tools/tests/test_atmosphere.py` checks that the leather is dark brown,
    that its creases stay thin and apart from the grain, and that all three
    shipped maps are the current bake (in under a second).
- **Cost:** about 2.9k triangles for the left arm and 1.5k for the right, in 2
  meshes (3-4 surfaces each), down from 30 mesh instances.
- **Judged by eye:** "reads as gloved hands" is the maintainer's call. The
  evidence is the `hands` capture view and `shots/contact_14_hands.jpg`, beside
  the old hands and the mood board. There are no licensed reference photos in
  the repo, so the board stands in for them.
- **Not yet:** the hands hold nothing, and the pose is symmetric. ATM-12 asks
  for hands "holding a lens", so it stays partial. An asymmetric pose with the
  left hand raising the Seamfinder, or a tool in the right, would reuse
  `Hands.arm` with other curls and wrists. The creases run one way in each
  projection rather than following the knuckles and wrist.
