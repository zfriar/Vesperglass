# Stand it on the sea: foundations, footings and the rock

Spec: [019 Each level a place](../specs/019-each-level-a-place.md) · ADRs: [0043](../adr/0043-one-site-plan.md), [0044](../adr/0044-sea-fortress-walls.md)

Use this guide when you add a building, a wall or a raised floor that the
player can see from the sea. The keep is a sea fortress on one rock.
Nothing in it stands on the air, and nothing stops above the water.

### 1. Find the water
Each scene has its own tide:
- the Prologue and the Ward: `main.HUB_TIDE_LEVEL` (-13.5);
- the Saltbreak causeway: `SaltbreakBuildings.SEA` (-7.2).

A support goes down to 1 m below its tide. The constants that do this are
`HubBuilder.FOUNDATION_BOTTOM` and `KeepBuildings.SEA_FOOT` (both -14.5).
If you add a new depth, add it as a constant and add it to the smoke
check that compares it with the tide.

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

### 5. Prove it, and prove the test
- Add a smoke check that reads the real meshes (their bounds in world
  space) and compares them with the tide.
- Then break the code on purpose (put back the old depth) and run the
  smoke test again. **It must fail.** The first foundation check passed
  with the old depth, because the dressing merge (PRO-7) joins each plinth
  with its deeper skirt. A check of the builder's constants closed that
  gap.
- Make a before and after contact sheet from the sea
  (`keep_vista_west`, `keep_vista_north`, `saltbreak_wreckers_loft`).

### 6. Record it
Mark the ADR's progress with the evidence, and update the architecture
block in HANDOFF.md.
