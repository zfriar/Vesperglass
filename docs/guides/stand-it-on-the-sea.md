# Stand it on the sea: foundations, footings and the rock

Spec: [019 Each level a place](../specs/019-each-level-a-place.md) · ADRs: [0043](../adr/0043-one-site-plan.md), [0044](../adr/0044-sea-fortress-walls.md)

Use this guide when you add a building, a wall, a vault or a raised floor
that the player can see from the sea, or a view of the keep from far away. The keep is a sea fortress on one rock.
Nothing in it stands on the air, and nothing stops above the water.

### 1. Find the water
The Ward's floor is the site's vertical datum and its sea is at
`main.HUB_TIDE_LEVEL` (-13.5). The Keep summit is 20 m above the Ward, so
the Prologue's local sea is at `main.KEEP_TIDE_LEVEL` (-33.5); its coastal
vista is lowered by the same 20 m. The Saltbreak causeway is at its high
tide, `SaltbreakBuildings.SEA` (-7.2).

A support goes down to 1 m below the local sea. The Keep's
`HubBuilder.FOUNDATION_BOTTOM` and `KeepBuildings.SEA_FOOT` are both -34.5;
Ward and Saltbreak footings use their own scene's tide. If you add a new
depth, add it as a constant and to the smoke check that compares it with
that scene's tide.

### 2. Carry the walls, not only the floor
A room's walls stand outside its rectangle. A plinth that is the size of
the room leaves the outer part of each wall over nothing. Grow the plinth
by the wall thickness and a margin (`_rect(room).grow(WALL_THICKNESS + 0.2)`),
and take its top to 2 cm under the floor's top, so no gap runs under the
walls and the faces do not flicker.

Keep shafts open: a room with an undertide (`treasury`, `pit`) stops its
plinth under the undertide, and a room over a well gets a lined shaft
(`_line_well`), not a plinth.

### 3. Give a raised block a footing
On the causeway, a slice block that stands on the air gets a footing from
its underside to the sea. Add its name to `SaltbreakBuildings.FOOTED`.

**Each name must be unique.** Godot gives the second node with the same
name a generated name, such as `@Node3D@123`. A pass that finds blocks by
name then does not find it. Name twins apart ("south" and "north", "1"
and "2"). The smoke test `_test_footings` fails if a name on the list does
not match exactly one block.

### 4. Put the rock under it
In the Prologue, `HubBuilder._build_rock` puts three ragged tiers under
each room, from below the tide to `ROCK_TOP` (-10.0), under the undercroft
arcade. The rock is visual only: it has no collision. Keep its top under
every floor and every arch. A new room in `rooms` gets rock automatically.

### 4b. Give an outer wall its depth
A sea fortress has thick walls. The collision wall is 0.6 m
(`WALL_THICKNESS`); do not change it, because the routes and the bots
use it. Add depth as a visual skin outside it: `HubBuilder._skin_runs`
puts `SKIN_DEPTH` (1.0 m) of stone on each outer wall that the room owns,
from `FOUNDATION_BOTTOM` up to the wall top.
- The skin stops at each doorway. The stop is the door's reveal. Where the
  skin stands on both sides of a doorway, a lintel spans it.
- The skin keeps 0.6 m clear of all other rooms. Roof eaves hang out past
  their walls; the first skin went up through the annex's eaves.
- Anything that stands on the wall face (buttresses, lancets) moves out
  by `SKIN_DEPTH` where the skin is. If it does not, the skin hides it.

### 4c. Carry a vault's load to the floor
A rib that ends at a corbel halfway up a wall looks as if it floats.
Put a pilaster under it, down to a plinth on the floor
(`IndexNave._pilaster`). A pilaster's top is a small ledge, and the
cobweb placer hangs webs on ledges. A web on a pilaster's top then floats
at its edge. Set `Fittings.NOT_A_SURFACE` on the pilaster: the probes do
not count a mesh with that meta as a surface.

### 4d. Show the keep from far away at its true size
A chapter that sees the keep across the water builds it with `KeepModel`,
which reads the Prologue's rooms and towers. Do not build a far copy by
hand. A hand-built copy was five times too big, and it did not change
when the keep changed. Put the model where the sightlines of the
traversal tests (L1-7) can see it, and test its spans against
`KeepModel.footprint()`.

### 5. Prove it, and prove the test
- Add a smoke check that reads the real meshes (their bounds in world
  space) and compares them with the tide.
- Then break the code on purpose (put back the old depth) and run the
  smoke test again. **It must fail.** The first foundation check passed
  with the old depth, because the dressing merge (PRO-7) joins each plinth
  with its deeper skirt. A check of the builder's constants closed that
  gap.
- A test that reads a MultiMesh in a headless run gets zero transforms:
  the dummy renderer keeps no instance buffer. `HubBuilder._multimesh`
  stores the plan as the `xforms` meta. Read that.
- To prove that a visual piece has no place to stand in it, query the
  physics space with a box the size of the piece, less the parts where it
  touches other walls and eaves. It must find no collision.
- Make a before and after contact sheet from the sea
  (`keep_vista_west`, `keep_vista_north`, `saltbreak_wreckers_loft`).

### 6. Record it
Mark the ADR's progress with the evidence, and update the architecture
block in HANDOFF.md.
