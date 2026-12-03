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
| ATM-1 | Stone and grade are muted: in each atmosphere shot, the median saturation of mid-tones is at most 0.55. | `shot_stats.py --strict` | partial (2026-12-02: hub_hall 0.37, hub_balcony 0.36, hub_loft 0.48, hub_vault 0.55 pass; candles 0.59, gallery_start 0.60, orrery_chamber 0.57 miss, were 0.67-0.81) |
| ATM-2 | Stone reads slate, not powder blue: in each atmosphere shot, the median blue minus red of mid-tones is at most 28. | `shot_stats.py --strict` | verified (all seven at most 25, were up to 47; `make shots`) |
| ATM-3 | Chiaroscuro, not flat light: in each atmosphere shot, p90 - p10 luma is at least 50 and p10 is at most 12. LOOK-3's crush limit still holds. | `shot_stats.py --strict` | partial (hub_hall passes: p10 9, p90 61; the others hold p10 at 14-19. Lowering the ambient further crushed the moonlit shadows past LOOK-3, so the remaining range must come from brighter key lights, not the grade) |
| ATM-4 | Warm pools carry the interiors: in each candlelit atmosphere shot (all but hub_loft), warm highlights cover at least 1% of the world area. | `shot_stats.py --strict` | partial (gallery_start 1.9%, hub_hall 2.3%, hub_vault 8.3%, candles 1.1% pass; hub_balcony 0.2% and orrery_chamber 0.1% have no candle in view) |
| ATM-5 | The saltstone does not visibly repeat: on a simulated 10 m wall (albedo x macro layer, as the game projects them), adjacent 2.5 m tiles correlate at most 0.80 (it is 1.0 without the macro layer). Courses are 0.3-0.5 m high, with at least 24 blocks per tile. | `tools/tests/test_textures.py` | verified (adjacent tiles correlate 0.56-0.71, bare tile 1.0; 6 courses, 28 blocks; mutation-checked: transparent macro, four courses) |
| ATM-6 | No regression: LOOK-2..4 strict stats pass; a paired A/B shows no more than +0.5 ms GPU at the gallery and Chart Hall; the route bots still finish. | `make shots`, A/B, `make test` | verified (paired A/B of the macro layer: +0.03 ms gallery, +0.18 ms Chart Hall, -0.04 ms roof; strict LOOK stats and `make test` pass) |
| ATM-8 | Blocks stand proud of a recessed mortar bed, each on its own plane, in courses of varying height: in the saltstone height field, faces sit at least 0.6 above the joints and the bed below the wall plane; each block's height follows its own random proudness (correlation >= 0.5); the tallest course is at least 1.15x the shortest. The arris wear varies per block, from crisp to worn. | `tools/tests/test_atmosphere.py` | verified (mutation-checked: flat blocks, even courses, no mortar bed) |
| ATM-7 | Every atmosphere change ships a before/after contact sheet with the mood board's interior panels for reference. | `shots/contact_*` | verified (`shots/contact_09_atmosphere.jpg`) |

**How (2026-12-02).** The saltstone tile is plausible slate (about 0.1
linear; `#253544` is how it looks by moonlight, not its albedo), in 6 courses
of varying height with proud, tilted blocks. A 12.5 m grime-and-salt layer
rides on a second triplanar projection as a Compatibility-safe detail layer
(no custom shader). The mosaic's slate is muted and the stone and floor tints
are neutral, so the textures carry the hue. The ambient is a dim near-neutral
fill (0.6), the moon is stronger (2.0) to pick out cool planes, the candles are
about 1.75x brighter, the base exposure is 1.6 and the grade saturation 0.82.
`shot_stats.py` prints the ATM bands as MISS until they are verified
(`--atm-strict` gates them).

**What is left** (the partial rows) needs light design rather than grading:
brighter key lights where the frame has none (lit windows, lanterns, light
spilling through doors), roofs to close the teal sky out of interiors, and
less mosaic floor. Then retune the ambient. Out of scope here: wall relief in
geometry, roofs and vaults (HANDOFF step 3), the renderer spike (step 1).
