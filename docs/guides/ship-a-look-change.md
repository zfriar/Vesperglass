# Ship a change to the look

Spec: [003 Look](../specs/003-look.md), [002 Renderer](../specs/002-renderer.md) · ADR: [0002](../adr/0002-compatibility-renderer.md), [0016](../adr/0016-renderer-spike-keep-compatibility.md)

### 1. Capture the before
```sh
godot --path . --script tools/capture.gd -- --out=shots/before_<topic>
```

### 2. Change the source of truth
Change materials and lights in the builders, or art in the generators in `tools/`
(then run `make art` and commit the regenerated output). Never edit generated
assets by hand.

### 3. Capture and measure the after
```sh
make shots   # all viewpoints, the HUD set at 1080p, strict image statistics
```
No shot may be blown (<1%) or crushed (<20%), and stained glass must keep 4 or
more jewel hues with under 2% clipped.

### 4. Look at every image
The statistics catch exposure, not taste. Compare against `assets/moodboard.png`
and `ART_DIRECTION.md`.

For a material change, take one shot under Forward+ as well. It shows terms that
Compatibility draws only faintly, such as emission on lit stone (REN-6):
```sh
godot --rendering-method forward_plus --path . --script tools/capture.gd -- \
  --out=build/fplus --only=hub_hall,gallery_start
```

### 5. Keep the evidence
```sh
.venv/bin/python tools/contact_sheet.py shots/before_<topic> shots/current \
  shots/contact_NN_<topic>.jpg "Title (before / after)" vault candles ...
```
Commit the contact sheet (elephant). The capture folders are goldfish.

### 6. Check the cost
If you added lights or meshes, run `tools/light_audit.gd` (no surface over the
per-object cap) and `make profile`: every view must show `ok`, which is a p95
frame time at or under 16.7 ms (SHIP-10). If a view's average stays at
16.7 ms, vsync is still on and the numbers are not valid.
