# Add a room to the hub

Spec: [009 Level design](../specs/009-level-design.md) · [011 Atmosphere](../specs/011-atmosphere.md) · ADRs: [0005](../adr/0005-prologue-hub.md), [0006](../adr/0006-level-graph-as-data.md), [0007](../adr/0007-orrery-return-fold.md)

### 1. Put it on paper
Add the room to `ROOMS` in the level's table: `levels/prologue_hub.gd` for
the Prologue, `levels/ward_hub.gd` for Level One (ADR
[0018](../adr/0018-ward-as-hub-with-a-watch.md)). Give `centre` (y is the
floor height), `size` (x by z), `fiction`, the 4D `idea` it teaches, and the
landmarks it `sees`. Builder keys: `walls` (height; 0 for none),
`mezzanine`, `open` sides, `oculus`, `content: "existing"` (the level lays
the floors), `well` (walls go down to the sea over a drop) and `light_at`.
A new level calls `HubBuilder.new(self, ROOMS, LINKS)`, then
`build_shell()`.

### 2. Connect it
Add `LINKS` entries. Set `gate` if something must happen first
(`seals_2`, `heart`, `orrery_solved`); set `one_way` for drops. If the room
grants something, add it to `GRANTS`.

### 3. Prove the design before building
```sh
godot --headless --path . --script tests/level_graph_test.gd
```
Loops, a junction, gated progression, landmark visibility, floor heights and
the 60 x 60 m footprint must all still hold.

### 4. Let the builder make it
`HubBuilder` does these steps:
- It builds the floor and walls.
- It cuts a doorway where two linked rooms face each other within 4 m.
- It bridges gaps.
- It adds stairs between floor heights (visual steps over a ramp collider).
- It puts a ward in every gated doorway.

Put room-specific set pieces in their own `_dress_<room>` function.

Every built wall face also gets relief in dressed stone (ATM-13):
- a plinth and a cornice under the ceiling;
- a string course over the doorways on walls of 5 m or more;
- a frame round each doorway;
- pilasters at most 4.8 m apart.

So no bare run passes 6 m. `HubBuilder.build_relief` runs after all wall
dressing exists, so give your `_dress_<room>` pieces their final positions
before it runs:
- tall dressing (a window, a pier, a banner) breaks the wall, and pilasters
  space themselves round it;
- shorter things (a balcony slab, a stair) cut through the bands and pilasters.

Two rooms side by side share one wall. "Side by side" means closer than a
wall's thickness, with at least 1 m of wall height in common. The room whose
side spans the other's owns the wall.
- Where the rooms overlap, the wall rises to the taller room's top and drops
  to the lower floor. Elsewhere, it keeps its own room's height.
- The other room's face moves out to the far side of the wall, by up to 0.6 m.
  Keep dressing on a shared side clear of its first 0.6 m.
- That room's east and west walls reach past its corners. They stop at the
  shared wall's face, so they do not stand in the neighbor.
- Outside, the room's merlons and corner piers on that side stand on the
  shared wall. They stand there only where the room rises above its neighbor,
  as the sea gate does over the tide engine. Nothing stacked on the neighbor
  may cover them.
- A room stacked over another (the loft over the hall) never shares its
  neighbor's wall top.

Hub walls are in the `hub_wall` group (`HubBuilder.WALL_GROUP`), because
repeated sibling names get renamed. Three traversal tests guard them:
- `_test_hub_doorways_open` casts rays through every published doorway
  (`main.hub_door_frames`). It casts at the middle and near both jambs. It
  casts at head height above the floor at each end, and just under the head;
- `_test_hub_walls_stay_out_of_rooms` fails if a wall stands inside a room.
  A neighbor's shared wall along the side it serves is the exception. The
  test probes each served side every meter, up to the room's top and at both
  corners;
- `_test_hub_wall_relief` checks that each face lies on its wall's surface and
  that its pieces back onto it.

Each face is its own MultiMesh, so it gathers only the lights whose range
reaches it. The relief test also checks each face's free runs and pilasters
(`main.hub_wall_runs`).

### 5. Look at it
Add viewpoints to `tools/capture.gd` (scene `res://main.tscn`) and run
`godot --path . --script tools/capture.gd -- --out=shots/hub --only=<names>`.
Judge it against the mood board, then walk it with `make godot`.

### 6. Prove it is playable
Extend `_test_hub_critical_path` in `tests/traversal_test.gd` (inputs only),
add a ward case to `_test_hub_wards_hold_until_their_gates` if you added a
gate, and run `make test`.
