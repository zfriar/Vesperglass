# Wear a place: decay, varied, never repeated

Spec: [011 Atmosphere](../specs/011-atmosphere.md) (ATM-9, ATM-11, ATM-11b to ATM-11j) · ADR: [0038](../adr/0038-decay-in-the-shader-not-the-tile.md)

Use this guide to make a part of the keep look old: lost and tilted stones,
grime, cobwebs. The keep is decrepit, not ruined. Decay is an accent, and
each place must show why it is worn there.

The rule: **no decay is baked into a tiling texture.** A tile repeats (the
mosaic every 2.5 m), so baked damage repeats in a grid. Decay comes from the
shader, per stone and per copy of the tile, or from geometry that is placed
by probes.

### 1. Choose the kind of decay
- **On a tiled surface** (stone, flags, mosaic): a uniform of
  `shaders/stone.gdshader`. Go to step 2.
- **A thing in the room** (cobwebs, a fallen stone): geometry that probes
  for the stone it rests on. Go to step 5.
- **A texture laid once** (the Chart Hall's compass rose): it has no
  copies, so it can keep baked decay (`lay_tesserae(..., lost=0.01)`).

### 2. Give the surface an ID map
The stone shader needs to know which block each pixel is in. The generator
writes an ID map beside the albedo, `<name>_ids.png`:
- red and green: the block's center, in tile units (0 to 1);
- blue: 1 on the block's face, 0 in a joint or a brass strip.

`lay_tesserae` returns it as its fourth value. Add the map to `FLAT` in
`tools/write_imports.py`: an ID map must have no mipmaps (an average of two
centers is a third block). Check: `make art`, then open the map. Each stone
is one flat color.

### 3. Add the kit
Add the map to `StoneMaterial.KITS` (`levels/stone_material.gd`) with:
- `joint_share`: the map's mean of `1 - blue`. Far away, the shader fades
  the joints to this value. Add a test that the value is the map's true
  mean (`test_the_mosaic_ships_its_current_ids_and_true_joint_share`).
- the decay, for example `"lost": 0.015` (the share of stones gone where the
  world-space grime is heaviest);
- what suits the material: glass tesserae get little `face_strength` and
  `block_tilt`, because they are not dressed ashlar.

Then add the albedo to the list in `main.gd` that calls
`StoneMaterial.upgrade`, and to the same list in `tools/profile.gd`.

### 4. Vary it per place
Each level has a look in `StoneMaterial.LOOKS`: tint, salt bloom, soot
streaks, a tide line. Set a decay uniform there to change it for one level.
Give the reason in a comment (damp by the sea, soot by the lamps). Check:
capture the place before and after (`tools/capture.gd`), and make a contact
sheet with the mood board (`tools/contact_sheet.py ... --moodboard`).

### 4b. Wear that follows the world
Some wear comes from a thing in the world, not from the surface. The
level gives the shader a list of positions, and each pixel of stone
measures its distance to them. (The Compatibility renderer has no decals.)
The tables are in `levels/stone_material.gd`, one value per place, each
with its reason:

| Wear | Positions | Strength per place | Spec |
| --- | --- | --- | --- |
| Lost stones | none: a hash per stone, weighed by the grime | `LOST_BY_PLACE`, per kit | ATM-11g |
| Damp by the sea | none: a tide line in the look (`tide_height`) | `LOOKS` | ATM-11h |
| Soot above flames | the `flicker_light` group (`lamp_soot`, up to 64) | `SOOT_BY_PLACE` | ATM-11i |
| Footpaths | the hub's door sites (`HubBuilder.doorway_footpaths`, up to 48) | `FOOTPATH_BY_PLACE` | ATM-11j |
| Weather kept out of rooms | the rooms' volumes (`StoneMaterial.shelters(KeepModel.parts())`, up to 32) | the look's `weather` | ATM-11k |

**A rule by height alone also reaches inside.** The weather darkens stone
above 8.6 m, and the Bell Tower's lit inner walls went dark too. Ask of
each wear where it cannot reach (inside, under a roof, under water), and
give the shader that as positions or volumes. Test a point on each side
of the boundary, and one on the boundary that a wrong value moves (the
top of a roof).

To add a kind of wear of this sort:
- Add the uniforms (an array, a count and a strength) and a loop that
  stops at the count. Keep the array size as a constant in the shader and
  in `StoneMaterial`.
- Add a helper that returns the uniforms as a dictionary, and merge it
  into the `extra` argument of `StoneMaterial.upgrade` in `main.gd` and
  in `tools/profile.gd`.
- Keep it restrained: the soot darkens about 10% above an annex sconce,
  and the footpath brightens a doorway's floor about 7%.

**Prove it with a rendered probe.** A headless test does not compile the
shader for the real renderer, and the capture views may not frame the
effect. Write a probe in `build/` (one wall or floor, one lamp or door
spot), render it with `godot --path . --script`, and compare the luminance
at the effect and away from it, with the strength on and off. Record the
numbers in the spec row, and delete the probe.

### 5. Place things by probes
A web, a fallen stone or a drift of dust must touch the stone that holds it.
Do not trust the room data alone: a room's rectangle can include a
balcony or an open side. Use `levels/cobwebs.gd` as the model:
- The builder offers candidates (`HubBuilder.cobweb_corners`,
  `doorway_cobweb_corners`), chosen by a fixed hash so they stay in place.
- The placer probes each candidate with `Fittings.surface_along`, and
  places the thing only where every probe finds stone.
- `ceiling_above` skips all slice blocks. To find a doorway's head, which
  can be a slice block in every slice, use `surface_along` with
  `Vector3.UP`.
- A thing that a later pass can change must be in a group. PRO-7's merge
  (`_merge_static_dressing`) bakes every ungrouped primitive mesh under the
  dressing roots into one mesh, and the node is gone.

### 6. Prove it
- **A smoke check that can fail.** For placed things, record the corner and
  the directions as meta, and check that stone is within a few centimeters
  in each direction (`_test_cobwebs`). For a shader kit, check that the
  surface uses the stone shader with the uniform above 0.
- **A mutation.** Move the things 0.5 m off the stone, or leave the surface
  out of `StoneMaterial.upgrade`. The check must fail. Restore the code.
- **If nothing shows,** give the material an opaque red, unshaded color
  for one capture. If the red shows, the placement is correct and the
  texture or alpha is the problem.
- `make test tools-test docs`.

### 7. Record
- A spec 011 row with its evidence (the contact sheet, the check, the
  mutation).
- HANDOFF item 8b: what is done, what is next, and any cost for the
  packaging pass. The maintainer's direction is feel first: note the cost,
  and optimize at the end.
