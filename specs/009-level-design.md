# 009 Level design: a Keep worth breaking into

**Status of the slice (2026-12-01, maintainer review):** the architecture is
bland. Routes are straight lines (the Prologue runs east along `x`, the Orrery
Wing north along `z`), nothing opens up as you progress, and the place does not
feel like Vesperglass Keep. M1 proved the slice works; this spec is about
making it worth playing. It feeds milestones M2 (Arrival) and M3 (4D-native
feel) in [000](000-vision.md). Run the `grill-me` skill on the plan before building.

## What is wrong today

- One corridor per chapter: gallery -> vault -> Bell's Throat -> fold, then a
  separate straight wing. No loops, no choices, no return to a changed place.
- No progression: nothing learned or found later reopens or reframes an earlier
  space. The calibration jump is the only skill check.
- No sense of place: rooms are boxes with trim; there are few landmarks seen from
  afar, no vertical layering, and no hint of the Keep as a working building
  (cartographers' halls, tide machinery, living quarters, the bell).
- The HUD covers about a third of the frame (two dense panels and a 5-line
  opening notice), which works against immersion (see M2).

## Requirements

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| LD-1 | Each chapter's walkable space is a graph with loops, not a line: at least two cycles, and at least one point with three or more exits. | the authored room table (rooms + connections, build step 1), checked by a test; a surface-level graph from blocks was tried and rejected because a floor and the stairs on it form trivial "loops" (the straight Prologue scored 11) | verified on paper (`tests/level_graph_test.gd`: 2 loops, 5-exit Chart Hall) |
| LD-2 | Progression reopens space: every chapter has a shortcut or gate opened from the far side, and at least one earlier room changes meaning once a later 4D idea is learned (for example, a ghost bridge you could not read becomes your way back). | traversal bot routes before/after the unlock | verified (hub bot: wards open on seals, Heart and Orrery; ward test blocks before each gate, mutation-checked) |
| LD-3 | Landmarks orient the player: the Bell tower, the Orrery dome and the extraction fold are each visible from at least three rooms, and every room shows at least one of them through a window or opening. | capture viewpoints + visibility rays | partial: the Bell is seen through the oculus from the hall and the gallery doorway (captures); visibility rays still to do |
| LD-4 | The Keep reads as a real building with history: each room has a fiction purpose (chart hall, tide-engine gallery, bell loft, archive, quarters) with props that say so, built from the mood-board palette (saltstone, slate, worn brass, jewel glass, warm lantern pools, teal ghosts). | review against `assets/moodboard.png` and `ART_DIRECTION.md`; contact sheets | proposed |
| LD-5 | Verticality: every chapter uses at least three floor heights, and at least one 4D puzzle uses height (a slice that is a floor in one `w` and a ceiling in another). | geometry audit | verified on paper (8 floor heights) and in the hub geometry |
| LD-6 | 4D ideas are taught in space, not text: each new idea (slice, drift, shear, hypersphere, rotation, projection) is introduced in a safe room where failing costs nothing, then tested, then combined. | playtest notes; first-shift-within-60-s bot | proposed |
| LD-7 | Every new route stays proven completable and trap-free by the traversal bots (TRV-1..8 extended to new routes). | `tests/traversal_test.gd` | verified: completable: the hub's critical path and every chapter spawn to exit by real keys (`_test_hub_critical_path`, `_test_level_one_whole`, `_test_level_two_whole`, `_test_level_three_whole`), with no solid inside Alis on any frame (TRV-6). Trap-free: the full-w sweep (TRV-8) runs at the hub's new puzzles (under the Bell's corbel, by span two) and in every chapter's puzzle rooms (`_test_chapter_sweeps_never_trap`: gate landing, ink span, beside the Ward baffle, tide isle, sluice gangway, causeway edge, among the beacon's sliding stairs, at the plinth, the Index gap screens, the Lure bay screen, the oscillating gate); fails if the shift guard goes (the Index gate shifts inside her). Falls: the wing, the treasury, the sluice, the undertide, the decoy and span two return her (their tests). Footing for a sweep must hold in every slice: a band-limited perch drops her, and shifting back under it is rightly refused |
| LD-8 | The opening reaches a first player-made shift within 60 s, with no text block over two lines before it; the control list is on demand, not permanent. | bot + capture | verified: the hub's arrival (PRO-2): the bot's first shift comes at the tidal hatch well inside 60 s, and no notice before it runs over two lines (`_hub_arrival`). The control list is on demand: on arrival no visible label lists the controls, and H opens the field log, which does (`tests/demo_smoke.gd`). That check found the field log's label shadowed by a local, so the controls there never updated (the chalk case's CHALK V); fixed, with a check. Test loads now start a fresh game: the field log carries across chapter scenes, and chapters loaded first leaked their briefings into the hub's arrival |

## Approach

1. **Paper first.** Draw each chapter as a room graph (nodes = rooms, edges =
   doors/jumps/slices with their `w` bands) in this spec, grill it, then build.
2. **Data, not code.** Move level layout out of `main.gd` builders into data
   (room list + connections), so the graph tool, the bots and the builder share
   one source of truth.
3. **Rebuild the Prologue as a hub.** A central chart hall under the Bell with
   the gallery, vault, Orrery Wing and bell loft around it, linked by loops and
   one-way shortcuts, instead of a line.

## Draft: the Prologue as a hub (for review)

Vesperglass Keep sits on a sea stack. The Bell tower is its spine: every room
sees it. Alis crosses the Keep's working rooms around one central **Chart Hall**
under the Bell, instead of walking a corridor.

```
                         N  Orrery dome (optional wing, landmark)
                                 |
                         [Parallax Annex]
                                 |
 [Clerestory ledge +3.5] --- [ENTRY GALLERY] ==== [CHART HALL 0.0] ==== [VAULT]
          |  (high w)            |  calibration      |   oculus ^     \\   (Heart)
          +----------------------+                   |   [BELL LOFT +8]  \\
                                                     |    hypersphere     \\ flooded service run
                                              [TIDE-ENGINE GALLERY -2.5]---+  (solid only at low w;
                                                     |                         opened from the vault side)
                                               [SEA GATE: extraction fold]  S
```

| Room | Height | Fiction | 4D idea taught | Exits |
| --- | --- | --- | --- | --- |
| Entry gallery | 0 / +3.5 | the surveyors' gallery, glass of old charts | slice (calibration) | hall, annex, clerestory ledge |
| Clerestory ledge | +3.5 | window-walk for glaziers | slice + height | gallery (drop), hall balcony |
| Chart Hall | 0 | the map table of the Keep; the Bell overhead | (hub) | gallery, vault, tide engine, loft stair |
| Parallax Annex / Orrery | +2 .. +4 | observatory | drift, shear, rotation | gallery; dais shortcut back to the hall balcony |
| Vault | 0 | treasury of the Folded Heart | combine slice + drift | hall, service run |
| Bell loft | +8 | the Bell's Throat | hypersphere | hall (stair), oculus drop (one-way) |
| Tide-engine gallery | -2.5 | the machines that move the slices | drift as machinery | hall, service run, sea gate |
| Sea gate | -2.5 | the tide door | extraction fold | the end |

**Loops (LD-1):** gallery - ledge - hall balcony - hall - gallery; hall - vault -
service run - tide engine - hall. **Shortcuts (LD-2):** the oculus drop from the
loft into the hall; the service run, which can only be read and used once the
Orrery or tide engine has taught drift. **Landmarks (LD-3):** the Bell (oculus,
gallery windows, tide-engine arches), the Orrery dome (gallery north windows,
hall balcony), the sea-gate glow (tide-engine arches, vault grilles).

### Grill (self-review before building)

- *Can a new player get lost?* The hub has four exits; the Bell overhead and
  the objective readout give orientation. Each spoke shows its landmark from the
  hall door.
- *Does it break proven traversal?* Yes, by design: the routes change, so
  TRV-1..8 are re-proven on the new routes (LD-7) before the old layout is deleted.
- *Smallest version that can be judged:* the Chart Hall with its four doorways
  and the oculus, joined to the existing gallery and vault; then the loft; then
  the tide engine and service run. Each step is playable and tested.
- *Risk:* draw calls (2,900 already in the gallery). Build hub rooms from merged
  static meshes from the start.
- *Out of scope here:* wardens (M5) and new art generators; reuse current materials.

### Decisions (maintainer, 2026-12-01)

1. **Arrival through the roof.** Alis lowers in through the clerestory window at
   night, sees the Bell tower and the Chart Hall below, and lands on the gallery
   ledge (+3.5). Wordless; it shows the hub's layout before play starts (LD-8, M2).
2. **Compact interior hub,** about 60 x 60 m: every spoke visible from the Chart
   Hall, the Bell always overhead, merged static meshes from the start.
3. **The Orrery is required.** Its lessons (drift, shear) are a knowledge gate on
   the critical path: the tide engine, and the service run back from the vault,
   can only be read and crossed with what the Orrery teaches. So the Orrery's
   difficulty (TRV-9) is now on the critical path, and its first crossing must
   be a safe place to fail (LD-6).

### Build order

1. **Done:** the hub's room graph as data (`levels/prologue_hub.gd`), proven by
   `tests/level_graph_test.gd` before any geometry (LD-1, LD-2, LD-3, LD-5 on paper).
   The builder and the bots will read the same table.
2. **Done:** `levels/hub_builder.gd` builds the hub from the table
   (`prologue_hub.tscn`; `make hub`), the Chart Hall is dressed (the Chart of Four
   Waters, the tongueless Bell through the oculus), and the heist plays end to end:
   seal-, Heart- and Orrery-gated wards, the slice spiral around the Bell into the
   loft, the Bell's Throat, the oculus drop, the service run and the sea-gate fold.
   The Orrery's return fold carries Alis back to the balcony ([ADR 0007](../docs/adr/0007-orrery-return-fold.md)).
3. Arrival through the roof and a cut opening text wall (M2).
4. Bell loft and the oculus drop.
5. Tide-engine gallery, service run (Orrery-gated) and the sea gate; retire the old east corridor.
