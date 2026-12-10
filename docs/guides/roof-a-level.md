# Roof a level and add a hall

This guide shows how to put a chapter under the roof rule (spec 019, PLC-1)
and how to add a hall to an enclosed level such as the Drowned Index.

## 1. Declare the open air

In `main.gd`, add the chapter to `OPEN_AIR` with the boxes that are meant to
be under the sky:

```gdscript
const OPEN_AIR := {
	"level_three": [],
	"level_two": [AABB(Vector3(-10, -8, -40), Vector3(100, 30, 80))],
}
```

From now on, each whole-chapter run checks the places the bot stood.

## 2. Run the chapter

```sh
TRAVERSAL_ONLY=level_two_whole godot --headless --fixed-fps 60 --path . \
  --script tests/traversal_test.gd
```

The log prints `PLC-1: N of M places ... open to the sky`. The first failure
names a position and the route step.

## 3. Add a hall

In `levels/index_nave.gd`, add a row to `HALLS` and the wall between halls
to `ENDS`:

1. Set `spring` at least 4.46 m over the highest place she can climb to in
   the hall. `_test_index_nave_clearance` checks it.
2. Give the hall a `kind` and write its `_dress_<kind>` function: this is
   what makes it a place.
3. Add its gates to `ENAMEL` to set them in brass. A name matches exactly;
   end it in `*` to match a prefix (`"Drift lock one*"` takes the lock's high
   and low halves).

## 4. Roof a room in another level

`IndexNave.new(main, plan).build()` takes a plan: copy `SEA_ENTRANCE` and set
its halls, ends and footprint. Set `"outside": true` when the building is
seen from outside: it gets a gable roof, buttresses and footings into the sea.
For a room that is not a nave, raise its walls and lid it as
`levels/saltbreak_buildings.gd`, `levels/ward_buildings.gd` and
`levels/keep_buildings.gd` do (shared pieces: `levels/roofs.gd`), and append it to `main.roofed_rooms`
(name, rect, floor, roof). `_test_index_nave_clearance` checks every room in
that list. If she gets higher in a room by something that is not a slice
block (the Bell's Throat is a hypersphere), give the room a `reach`: the test
climbs from there.

## 5. Check the look

Run `make shots`. It must pass `--strict` (no LOOK-3 failure). Make a
before and after contact sheet with `tools/contact_sheet.py`.
