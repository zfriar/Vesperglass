# 011 Atmosphere: match the mood board's values

The maintainer finds the Keep "cartoony and repetitive". Measured against the
mood board's interior panels (`assets/moodboard.png`, "Story & atmosphere"),
the hub's median brightness is already right. What is wrong is everything
around it:

| Measure (world area of a 1280x720 shot) | Mood board interiors | Hub, 2026-12-02 |
| --- | --- | --- |
| Median saturation of mid-tones (luma 10-120) | 0.36-0.48 | 0.61-0.81 |
| Median blue minus red of mid-tones | -18 to 23 | 27-68 |
| Shadows, p10 luma | 2-7 | 7-44 |
| Highlights, p90 luma | 87-158 | 43-127 |
| Warm highlights (hue < 0.14 or > 0.95, S > 0.35, V > 0.45) | 1.2-11.5% | 0-3.9% |

So the stone is too blue and too saturated, the flat blue ambient light lifts
every shadow, nothing is truly bright, and the warm pools barely register. The
stone texture also repeats visibly: 4 courses of 3-4 blocks every 2.5 m, with a
checkerboard of block brightness.

**Measuring.** `tools/shot_stats.py --strict` checks the atmosphere set:
gallery_start, hub_hall, hub_loft, hub_vault, hub_balcony, candles and
orrery_chamber. It crops away the HUD panel (left 36%) and the hands (bottom
third) so it measures the world. The exterior views (sea gate, roof) are judged
by eye against the hero panel. The bands are the mood board's, slightly widened.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| ATM-1 | Stone and grade are muted: in each atmosphere shot, the median saturation of mid-tones is at most 0.55. | `shot_stats.py --strict` | partial (2026-12-03, `make shots`: hub_hall 0.37, hub_balcony 0.36, hub_loft 0.47 pass; hub_vault 0.55+ now misses by a hair (just under on `main`), because the stouter brass candelabra (ATM-10) show more lit brass; candles 0.57, gallery_start 0.59, orrery_chamber 0.57 miss; the baseline was 0.67-0.81) |
| ATM-2 | Stone reads slate, not powder blue: in each atmosphere shot, the median blue minus red of mid-tones is at most 28. | `shot_stats.py --strict` | verified (all seven shots at most 25; the baseline went up to 47) |
| ATM-3 | Chiaroscuro, not flat light: in each atmosphere shot, p90 - p10 luma is at least 50 and p10 is at most 12. LOOK-3's crush limit still holds. | `shot_stats.py --strict` | partial (1/7: orrery_chamber p10 6, p90 61; hub_hall p10 14, p90 61 (2026-12-03; `main` the same); the others hold p10 at 14-19. With the first, darker albedo, an ambient of 0.5 crushed hub_roof_east to 26% (LOOK-3 allows 20%), so the rest of the range must come from brighter key lights, not the grade) |
| ATM-4 | Warm pools carry the interiors: in each candlelit atmosphere shot (all but hub_loft), warm highlights cover at least 1% of the world area. | `shot_stats.py --strict` | partial (3/6 since ATM-10: gallery_start, hub_hall, hub_vault pass; candles fell from about 1% to 0.6-0.8%, because the ornate fittings' flames (11 cm, about three times life) are smaller than the old 5 cm spheres; hub_balcony 0.2%, orrery_chamber 0.1% fail. Key lights, not bigger flames, are the fix) |
| ATM-5 | The saltstone does not visibly repeat: on a simulated 25 x 12.5 m wall (albedo x macro layer, as the game projects them), neighbouring 2.5 m tiles, across and down, correlate at most 0.80 (it is 1.0 without the macro layer). Courses are 0.3-0.5 m high, with at least 24 blocks per tile. | `tools/tests/test_atmosphere.py` | superseded by ATM-9 (courses 0.37-0.49 m, 31 blocks. The macro is large-scale weathering now: in the albedo-only model it brings neighbouring tiles to a mean of 0.90. Its first, near-black grime crushed whole walls once the shader put it in world space, so it was lightened. The repeat is broken per block in the engine, measured by ATM-9) |
| ATM-6 | No regression: LOOK-2..4 strict stats pass; a paired A/B shows no more than +0.5 ms GPU at the gallery and Chart Hall; the route bots still finish. | `make shots`, A/B, `make test` | partial (the macro layer: +0.03 to +0.18 ms. The stone shader on walls and floors (ATM-9, 11): paired A/B +0.4 to +0.8 ms at the gallery, roof and Chart Hall, over the +0.5 ms clause. The look layers are about 0.1-0.2 ms of it, and the rest is the floors going through the per-block shader. Kept on the maintainer's "detail first" call: the desktop holds 60 fps (Chart Hall p95 16.3-16.5 ms on the reference iGPU). The game is desktop-only, with no web tier ([ADR 0015](../docs/adr/0015-desktop-only.md)). Strict LOOK-2..4 pass on every view; `make test` passes) |
| ATM-7 | Every atmosphere change ships a before/after contact sheet with the mood board's interior panels for reference. | `shots/contact_*` | verified (`shots/contact_09_atmosphere.jpg`) |
| ATM-8 | Blocks stand proud of a recessed mortar bed, each on its own plane, in courses of varying height: in the saltstone height field, faces sit at least 0.6 above the joints and the bed below the wall plane; each block's height follows its own random proudness (correlation >= 0.5); the tallest course is at least 1.15x the shortest. The arris wear varies per block, from crisp to worn. | `tools/tests/test_atmosphere.py` | verified (mutation-checked: flat blocks, even courses, no mortar bed) |
| ATM-9 | The saltstone no longer repeats as a whole tile in the game. On three lit 25 m probes, one per triplanar projection (`tests/fixtures/material_probe*.tscn`, 10 x 5 tiles), the block surfaces of neighbouring tiles are compared after a high-pass, so tone offsets cannot hide repeating detail. Joints and arrises are masked out as the bond, which repeats by design. No pair may correlate above 0.80, and the 90th percentile must be at most 0.75. Every block in every copy of the tile differs in tone, plane, relief and dressed face. | `shot_stats.py` ATM-9 on `probe_*` (fails under `--strict`); `tools/tests/test_atmosphere.py` (the measure; the normal-turn identity); `tests/unit_test.gd` | verified (mean 0.59, p90 0.67, max 0.74, with the face detail fading out from about 20 m; without the shader 0.98, 0.99, 1.00. Mutation-checked: no per-block variation (1.00) and a hash without the tile cell (0.94) fail. The face normal's turn is pinned by a Hypothesis test that fails on the inverse turn. ABBA A/B +0.06 to +0.46 ms; [ADR 0011](../docs/adr/0011-stone-shader-per-block-variation.md)) |
| ATM-11 | Levels differ but stay one family: each level draws its own subset of the stone kit and its own uniforms (tone, warmth, wear, a tide line), and feature floors are mosaic only where the story asks for it. | `shots/contact_11_level_kits.jpg`; `tools/tests/test_atmosphere.py` (flagstone cut); `tests/unit_test.gd` (kits and looks) | verified (2026-12-03: flagstone floors everywhere but the Chart Hall, the vault and the Ward's archive; clear looks for the Ward, the Saltbreak and the Drowned Index, while the Keep's stays subtle, with soot to come with the fittings (ATM-10); all four new tests mutation-checked; [ADR 0012](../docs/adr/0012-level-stone-kits.md)) |
| ATM-12 | The first-person hands read as gloved hands holding a lens, not toys: plausible proportions and pose, worn leather and brass with PBR, lit by the scene (no flat colour), and steady at every viewpoint. | the `hands` capture and `shots/contact_14_hands.jpg` beside the old hands and the mood board (no licensed reference photos are in the repo); `tests/unit_test.gd` hands; leather tests in `tools/tests/test_atmosphere.py`; LOOK strict stats | partial (2026-12-03: rebuilt as a textured coat sleeve, worn leather gloves with knuckle rivets, and the Seamfinder's glass lens on the left wrist, from the fittings' lathe and sweep, with a leather PBR set. The meshes, anatomy and leather are unit-tested and mutation-checked, and strict LOOK passes. Open: the hands hold nothing yet (the pose is symmetric), and whether they read as gloved hands is the maintainer's call. [ADR 0014](../docs/adr/0014-procedural-gloved-hands.md)) |
| ATM-10 | Chandeliers and candelabra are as ornate as the mood board's: tiered wrought iron, scrolls, drip pans and many candles, readable as a silhouette against a lit wall. | `shots/contact_12_fittings.jpg` next to the board's panels; `tests/unit_test.gd` (sound meshes); `tools/profile.gd --ab=fittings` | verified, with two regressions (2026-12-03: a 2 m chandelier hoop with 18 candles in two tiers on scrolled arms, hung by a chain to whatever is above it; a candelabrum on a scrolled tripod with a domed foot, a cog knop and 5 candles; each candle's height and drips vary. The unit test checks winding, outward normals, candle counts and the chain's reach, and is mutation-checked. Cost +0.0 to +0.7 ms for all 21 fittings, p95 under 16.7 ms. Regressions: ATM-1 hub_vault 0.55+ (a hair over; prints 0.55 or 0.56 by run) and ATM-4 candles, now a failing shot (1% to 0.6%, the row falls to 3/6); both are recorded in their rows. [ADR 0013](../docs/adr/0013-procedural-ornate-fittings.md)) |
| ATM-13 | Hub walls are not flat slabs. Every built interior wall face has a plinth, a cornice under its ceiling, frames round its doorways, a string course where it is 5 m or taller, and pilasters on runs long enough to need them. Relief works round existing wall dressing (windows, piers, the vault Rose, balconies) and never pierces it. No bare run between corners, door frames, tall dressing and pilasters is longer than 6 m. Cost is within ATM-6 (+0.5 ms paired at the gallery and Chart Hall). | `tests/traversal_test.gd` `_test_hub_wall_relief`: fails with "hall east relief runs 6.1 m bare" at 8 m spacing, when pilasters are planned but not built, and when a face is dropped ("loft east has relief"); `tools/profile.gd --ab=relief`; `shots/contact_18_hub_relief.jpg` | partial (geometry verified: 26 faces, 252 pieces, 20 pilasters, longest bare run 4.7 m; paired cost +0.29 ms at the gallery and +0.41 at the Chart Hall. Rooms side by side (at least 1 m of shared wall height) now share one wall instead of two, each standing in the other room. `_test_hub_doorways_open` casts rays at head height above both floors of every doorway; it fails when the old sharing rule seals the gallery door, and when the hall's raised doorway to the tide engine is walled. The relief test checks each face lies on its wall (it fails if a non-owner's face is left inside the shared wall). The look is still short of the board: the relief reads at doorways and up close, but the rooms need roofs, rib vaults and key light) |

**How (2026-12-02).** The saltstone tile is plausible slate (about 0.1
linear; `#253544` is how it looks by moonlight, not its albedo), in 6 courses
of varying height with proud, tilted blocks. A 12.5 m grime-and-salt layer
rides on a second triplanar projection as a Compatibility-safe detail layer
(no custom shader). The mosaic's slate is muted and the stone and floor tints
are neutral, so the textures carry the hue. The ambient is a dim near-neutral
fill (0.65), the moon is stronger (2.0) to pick out cool planes, the candles are
about 1.55x brighter, the base exposure is 1.6 and the grade saturation 0.82.
`shot_stats.py` prints the ATM bands as MISS until they are verified
(`--atm-strict` gates them).

**What is left** (the partial rows) needs light design rather than grading:
brighter key lights where the frame has none (lit windows, lanterns, light
spilling through doors), roofs to close the teal sky out of interiors, and
less mosaic floor. Then retune the ambient. Out of scope here: wall relief in
geometry, roofs and vaults (HANDOFF), and the renderer (decided in ADR 0016).
