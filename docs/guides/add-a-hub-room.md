# Add a room to the hub

Spec: [009 Level design](../specs/009-level-design.md) · ADRs: [0005](../adr/0005-prologue-hub.md), [0006](../adr/0006-level-graph-as-data.md), [0007](../adr/0007-orrery-return-fold.md)

### 1. Put it on paper
Add the room to `ROOMS` in `levels/prologue_hub.gd`: `centre` (y is the floor
height), `size` (x by z), `fiction`, the 4D `idea` it teaches, and the
landmarks it `sees`. Builder keys: `walls` (height; 0 for none),
`mezzanine`, `open` sides, `oculus`.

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
`HubBuilder` builds the floor and walls, cuts doorways wherever linked rooms
face each other within 4 m, bridges gaps, adds stairs between floor heights
(visual steps over a ramp collider), and puts a ward in every gated doorway.
Room-specific set pieces go in their own `_dress_<room>` function.

### 5. Look at it
Add viewpoints to `tools/capture.gd` (scene `res://prologue_hub.tscn`) and run
`godot --path . --script tools/capture.gd -- --out=shots/hub --only=<names>`.
Judge it against the mood board, then walk it with `make hub`.

### 6. Prove it is playable
Extend `_test_hub_critical_path` in `tests/traversal_test.gd` (inputs only),
add a ward case to `_test_hub_wards_hold_until_their_gates` if you added a
gate, and run `make test`.
