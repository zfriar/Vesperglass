# 019 Each level a place in the keep

**Ask (maintainer, 2026-12-08):** "I think you need to do deep dives on art
for each of the levels, especially making them feel like unique places but
all part of the keep. I also don't love rooms without ceilings or that just
jut out of nowhere."

## What the captures showed (2026-12-08, `shots/art_before`)

- The rooms added for the full-length chapters (spec 018) are walls 3.6 m
  tall under the sky: Level Three's Act III (x 52 to 170), and Level Two's
  Index rooms (the surge, the stacks, the reading room).
- The Level Three maze had pointed arches, but they were boxes, and there
  was no roof over them. The bot stood under the open sky in 180 of the 181
  places it stood in Level Three.
- Gates, locks and the reliquary are flat panels of bright pink, not the
  mood board's oxblood enamel set in brass.
- `make shots --strict` failed on five shots on `main` (LOOK-3, crushed
  black): `hub_hall_wall`, `hub_warden`, `hub_warden_ghost`, `ward_lamp_walk`
  and `index_turning_gallery`. The PR checks do not run the shots.

## The rule

A level is a building in the keep, or part of the keep's outside, never a
room in a void.

1. **Roofed.** Where she can stand, there is a roof, unless the level says
   the place is open air on purpose (a street, a causeway, a rooftop). The
   roof is solid in every slice, so it also stops a jump out of the room.
2. **Grounded.** A wall stands on something: a floor, a foundation, the sea.
   An outside face shows its building: buttresses, roofs, the keep behind.
3. **A place.** Each level has its own character (materials, light, signature
   props). All levels share the keep's one masonry: saltstone, worn brass,
   oxblood enamel, tidal glass, pointed arches (the mood board).

## Requirements

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| PLC-1 | Each chapter declares its open air (`OPEN_AIR` in main.gd). Everywhere the bot stands in a whole-chapter run, outside those zones, a ray up from her head meets solid architecture within 16 m. | `_check_roofed` in each whole-chapter run, mutation-checked | verified (every chapter, 2026-12-09) |
| PLC-2 | A roof never stops a jump the level asks for: each hall's springing line is at least a jump, a head and slack (4.46 m) over the highest place she can climb to in it. | `_test_index_nave_clearance` (every room in `roofed_rooms`), mutation-checked | verified (Levels Three, Two and One, and the Keep) |
| PLC-3 | Each level has its own character and shares the keep's masonry. | contact sheet against the mood board, per level | verified (every chapter, 2026-12-09) |
| PLC-4 | Gates, locks and reliquaries are oxblood enamel set in worn brass: a frame, mullions, rivets and a Fourfold boss, shown only while the gate is solid. | `enamel_gate_frame` count in `_test_index_nave_clearance`; captures | verified (every chapter, 2026-12-09) |
| PLC-5 | `make shots` passes `--strict` (no LOOK-3 failure) at the end of each level's pass. | `tools/shot_stats.py --strict` | verified (every shot, 2026-12-09) |
| PLC-6 | The shots run in CI, so a dark or broken look blocks a PR. | a CI job that renders the shots (Compatibility under a virtual display) | deferred (2026-12-09): too slow; `make shots --strict` stays a local step |
| PLC-7 | The Keep reads as one sea fortress from outside: stone lighthouses, islands with walls and halls, and aqueducts and walkways that tie the islands to the Keep. All of it is scenery, without collision. | the `keep_link` and lighthouse checks in `tests/demo_smoke.gd`, mutation-checked; the `keep_vista_*` shots | verified (2026-12-09) |
| PLC-8 | **Links go somewhere** (the architecture review, item 4, 2026-12-12). A link that meets a wall of the Keep goes into it: the two aqueducts that reach the Keep (the East aqueduct, into the treasury; the Reliquary aqueduct, into the Orrery chamber) end at an inlet, a headwall a little proud of the wall with a dark culvert mouth over the channel, an iron grille, a hood and a keystone (`KeepVista.link(..., inlet)`). The two roofed walks (the Bellward walk at the gallery, the Shoal walk at the annex) end at a door: a 2.4 m porch (it clears the skin where the walk meets the wall at a slant), a pointed frame, an oak leaf with iron straps, a step, and a lamp with a small warm light. Visual only. | `tests/demo_smoke.gd`: each inlet has the Keep's collision wall within 2.5 m behind its mouth (a physics ray; the links have none), and both aqueducts have one. Each also stands in the open: no collision at its face (a point query) and not inside the skin. Mutations: no inlets fails; the East inlet at the water gate's end fails (nothing behind it); a 0.6 m porch fails (the Bellward door inside the gallery's wall). Capture views `hub_east_aqueduct_inlet`, `hub_reliquary_aqueduct_inlet`, `hub_bellward_walk_door`, `hub_shoal_walk_door`; `shots/contact_80_aqueduct_inlets.jpg`, `shots/contact_82_walkway_doors.jpg`. | verified |
| PLC-9 | **No blind exteriors** (the architecture review, item 4, 2026-12-12). The Ward's halls had bare outside walls (the Registry's long north face): the Ward built its shell and skin, not the Prologue's facade pass. `HubBuilder.build_facades(skin_map, parapets)` now dresses both chapters: buttresses and warm lancets on every outside face, standing on the skin; the Prologue adds merlons and spired corners (`parapets`), the Ward does not (its halls carry gable roofs). Visual only. | `tests/demo_smoke.gd`: the Ward has buttresses (26) and lancets (44), and no buttress holds collision inside it (a box query, less 0.1 m where it meets its wall). Mutations: the Ward without facades fails (0 and 0); buttresses pushed 1.5 m inward fail (in the Row's west wall and others). The Prologue's checks pass unchanged. `shots/contact_81_ward_facades.jpg` (`ward_roofs`: lancets and spired buttresses on the Registry's face). | verified |
| PLC-10 | **The Index's halls differ in section** (the architecture review, finding 12, 2026-12-12). Four halls shared one section (springing 6.2 m, rise 6.7 m): a tube 170 m long. The width is the level's (its walls to head height); the height and the vault are each hall's (`IndexNave.HALLS`: `spring`, `rise`, `transverse`). The Sounding Choir springs at 8.0 m under a steeper vault (rise 8.4 m; crown 16.4 m against 12.9 m), and the Drift Locks stand under broad transverse arches (1.1 m by 0.62 m, not 0.42 m ribs). The end walls between halls rise to the taller hall's springing and vault. | `tests/demo_smoke.gd`: at least three sections among the six halls (mutation: the old table fails with two). A probe measured the vaults' crowns. `tests/traversal_test.gd` (`clearance`, PLC-2) passes: every springing line stays at least 4.5 m over the highest place she can stand. New capture views `index_choir_vault`, `index_locks_vault`; `shots/contact_83_index_sections.jpg`. | verified |
| PLC-11 | **The tide engine reads as an engine** (the architecture review, finding 8, 2026-12-12). Its roof spanned 14 m with no support. A segmental arch (twelve voussoirs; a pointed arch would need a 7 m rise in a 5 m room) springs across the room from each pair of wall piers, and the machine hangs from the arches: a brass walking beam on a pivot over the tide channel, and two piston rods down into the water near the walls, on stone blocks. The arches and the beam are visual and overhead; the rods stand in the open, so they are solid. | `tests/demo_smoke.gd`: three arches (36 stones, a multiple of 12), one beam, two solid rods. Mutation (no arches): fails with 0 stones. The traversal routes through the tide engine pass with the rods in place. `shots/contact_84_tide_engine_arches.jpg` (`hub_tide_engine`, `hub_sea_gate`). | verified |
| PLC-12 | **The sea gate reads as a gate** (the architecture review, finding 8, 2026-12-12). Its door was a glass panel in a box. The ward keeps the seam look that all four wards share (the fiction: a seam held shut). An iron portcullis with brass bands stands down just behind it on the sea gate's side, and draws up into the masonry over 2.4 s when the Heart opens the ward. Only the door into the sea gate has one (the vault's door also opens on the Heart). Visual: the ward block keeps the collision. While shut, the portcullis is a child of the ward (LD-7 lets a closed ward stand in a doorway, never loose dressing); main hands it to the level when the ward opens. | `tests/traversal_test.gd` LD-7 passes (the first build, loose in the level, failed it: 18 doorway probes). `tests/demo_smoke.gd`: one portcullis in the hub, visible; after the Heart, hidden and more than 3 m up. Mutation (no lift): fails. `shots/contact_85_sea_gate_portcullis.jpg` (`hub_sea_gate`). | verified |

## Level Three: the Drowned Index (done)

The Index is one vaulted nave under the keep, six halls long
(`levels/index_nave.gd`). Each hall is its own room, closed at both ends by a
wall and a pointed tympanum, with a door framed in a pointed arch.

- **The shell.** `levels/vaults.gd` builds a pointed (two-centred) barrel
  vault as one mesh per hall: the web, ribs swept along the same arch, a
  ridge rib with brass bosses, and the tympana. The web and the tympana have
  trimesh colliders, solid in every slice. Shafts stand on corbels under each
  rib. Each bay has a lancet: tidal glass (the sea outside, lit) or blind.
- **The halls.**
  - The Stacks (the maze): bookcases, columns, chandeliers, as before.
  - The Turning Gallery: great brass wheels on the walls, chains into the
    chasm, tidewater glowing at its foot, a chandelier over each landing.
  - The Sounding Choir: ranks of organ pipes on both walls and a pipe front
    over the east door.
  - The Drift Locks: each lock in an iron frame, valve wheels, a brass pipe
    run along both walls.
  - The Fold Cradle: an armillary of brass rings turning over the cradle,
    with a glass core lit teal.
  - The Heart: the Fourfold Rose in the east tympanum, candle stands, and the
    reliquary under a brass pinnacle.
- **Removed.** The old cavern shell (its end wall at x 62.5 cut across the
  Turning Gallery and blacked out its shot), the maze's box arches and its
  truss roof. The blackwater stops at the east seal.
- **Evidence.** PLC-1: 0 of 181 places open (was 180), and 179 when the
  vault's collider is taken away. PLC-2 fails with the heart springing at 7 m.
  `index_turning_gallery` is 5.4% crushed (was 34.8%). The route is unchanged:
  53 beats in 98 s. Contact sheet: `shots/contact_46_drowned_index_nave.jpg`.

## Level Two: the Saltbreak Causeway (done)

The causeway, the tide isle, the loft yard, the helix and the stairs stay open
to the sky: the kites hunt there (`OPEN_AIR`, four zones round the two
buildings). The rooms are roofed, and every building stands in the sea.

- **The Index's sea entrance.** The surge antechamber and the flooded stacks
  under the reading room are now one building, in the Drowned Index's
  masonry. `IndexNave` takes a plan: `DROWNED` (Level Three) or
  `SEA_ENTRANCE` (two halls, x 94.6 to 147.6, springing at 9.7 m, the
  height of the surge walls). A plan seen from outside (`outside`) gets a
  slate gable roof with a brass ridge, buttresses at each rib, the Fourfold
  Rose in the west gable, a lamp at the sea door, and footings into the sea.
  The antechamber's walls run the full length; the reading hall's own walls
  went.
- **The beacon tower.** The beacon gallery's walls rise to 12.1 m: from the
  plinth she can climb the niche's pillars to its lintel (7.6 m). A lantern
  room with lit lancets on each face, a slate spire and a brass finial; the
  keeper's lamp and a chandelier inside. The tower's east wall over the lit
  wall opens with it (`beacon_east_upper`). The open sky had left a jump from
  the niche over the east wall before the beacon was lit; the wall closes it
  (`_test_beacon_tower_closed`, mutation-checked).
- **The cistern well-house.** Its walls rise to a roof at 6 m, open on the
  isle side under a beam, so she still drops in off the gangway.
- **Footings.** The cistern, the beacon gallery, the seal shaft, the sluice
  pillars, the outer stair's piers, the tide stair head and the sea door
  landing go down to the sea (`levels/saltbreak_buildings.gd`).
- **Gates.** The surge gate and the sea door are set in brass. The sea
  door's stone posts are now "Sea door post", so the name prefix does not
  frame them.
- **Evidence.** PLC-1: 0 of 137 places open (was 120). PLC-2 covers every
  room the builders roof (`roofed_rooms`); it failed on the tower at 9.4 m
  (1.8 m over the niche lintel) before the tower went to 12.1 m.
  `saltbreak_beacon_stair` is 8.9% crushed with the lamps (22.9% without).
  The route is unchanged: 79 beats in 92 s. Contact sheet:
  `shots/contact_47_saltbreak_buildings.jpg`; outside views:
  `saltbreak_sea_entrance`, `saltbreak_beacon_tower`.

## Level One: the Unwritten Ward (done)

The square, the water stair and Scriveners' Row are streets, open to the sky;
so is the sea wall east of the Chord Tower (the ink span, the Approach, the
lamp-walk). The rest is roofed (`levels/ward_buildings.gd`). The Ward is the
keep's quarter of clerks: timber and slate over the keep's saltstone, and a
brass quill for a weathervane.

- **The Registry.** A lid at its wall top (8.5 m; its steps reach 1.8 m).
  Inside, oak tie beams on arched braces from stone corbels, and lamps on
  chains. Outside, a slate gable with stone gable ends.
- **The belfry.** Its walls rise from 7 to 10.2 m: from the far bell's perch
  she can climb the phase baffle to 5.4 m. A bell stage over a string course,
  with louvred lancets, an oak bell frame, sconces at the bells' height, a
  slate gable and the quill.
- **The Chord Tower.** A lid at 9 m, now the floor of its open bell stage
  (the stage's piers stood on the air). An east wall with a pointed door onto
  the ink span: the tower was open to the sea.
- **Passages.** Lintel slabs over the passages from the square to the belfry
  and the tower, and over the Registry's tower door.
- **The strip's arches** (L1-9) each stand in a building (`WARD_ARCHES`):
  the square's gate arch on the south wall over the water stair, a
  transverse arch in the tower, a diaphragm arch across the belfry. Each
  keeps its fractured crown. The third arch stood on the sea wall east of
  the tower; the second stood free across the square.
- **Gates.** The lamp-walk gate, the belfry's phase baffle, the Registry door
  bar and the Chord shutters are set in brass. `frame_enamel` now matches a
  name exactly, or as a prefix when the entry ends in "*", so the lamp-walk
  gate's piers are not framed with it.
- **Evidence.** PLC-1: 0 of 121 places open (was 110). PLC-2 fails with the
  belfry roof at 9.0 m (3.6 m over the phase baffle). The climb skips a top
  that another block stands on (the old wall tops under the raised walls).
  `ward_lamp_walk` is 2.7% crushed (was 23.8%): lanterns on the gate's piers.
  The route is unchanged: 47 beats in 73 s. Contact sheet:
  `shots/contact_48_ward_buildings.jpg`; outside views: `ward_roofs`,
  `ward_tower_door`.

## The Prologue: the Keep

Alis arrives on the clerestory roof walk: the one place in the Keep open to
the sky (`OPEN_AIR`). The rest of the Keep is roofed (`levels/keep_buildings.gd`;
shared pieces in `levels/roofs.gd`).

- **The Bell Tower.** The bell loft's walls rise to 17.4 m
  (`PrologueHub.ROOMS`, so the shell's merlons and spired corners rise with
  them). She climbs the Bell's Throat to the ringer's corbel at 12.6 m; the
  room states that `reach`, because the Throat is a hypersphere, not a block.
  A louvred bell stage, the bell's headstock on oak beams, a chandelier, and a
  slate spire with a brass finial: the Keep's landmark from the sea.
- **The gallery.** A lead roof behind its parapet at the wall top (8.5 m),
  under the sight line from the roof walk to the Fourfold Rose. Oak beams on
  corbels inside. Over the window walk, under the clerestory screen, a glazed
  lantern with jewel lancets: the tidal hatch drops into it.
- **The low rooms.** The treasury, the service run (its walls raised to 3.4 m),
  the tide engine, the sea gate, and the passages to the tide engine: lead
  roofs at their wall tops.
- **Gates.** The calibrated wards in the doorways are set in brass
  (`"Ward_ *"`); the treasury's thread curtain is not.
- **Light.** Sconces along the Chart Hall's south wall under the loft, and over
  the window walk's stair. The three hall shots that failed LOOK-3 on `main`
  now pass, and `make shots --strict` passes for the whole game.
- **Evidence.** PLC-1: 0 of 104 places on the hub path open (was 100). PLC-2
  fails with the tower's roof at 15 m (2.4 m over the corbel); it passed
  before the room stated its reach, which this pass found. `hub_hall_wall` is
  4.0% crushed (was 20.9%), `hub_warden` 7.5% (was 21.1%). The route is
  unchanged: 56 beats in 63 s. `hub_hall` now misses ATM-3 by a little (its
  range is 45, not 50): the moonlit sky through the oculus is gone. Contact
  sheet: `shots/contact_49_keep_roofs.jpg`.

## The Prologue: the north wing

The open air is now only the clerestory roof walk and the Orrery crossing:
the islands and slanted spans over the sea. Both ends of the crossing are
buildings (`KeepBuildings._annex`, `_orrery`).

- **The Parallax Annex.** A stone hall from the gallery's north door to a
  pointed door onto the tidal stepping stone, its walls down into the sea, a
  lead roof under a slate gable, sconces along the tide steps. The roof is 7.0
  m, a jump and a head over the dais.
- **The Orrery chamber.** An observatory on footings in the sea, walled to its
  floor's edges, its door where span two lands. A cornice, four corner
  pinnacles, and a verdigris dome ringed in brass on a drum: the landmark from
  the roof walk, beside the Bell Tower. Inside, the ceiling is the night the
  orrery models (brass stars on blue) under two hanging lamps. The nave arches
  widen so that their feet meet the walls; the candelabra move in, clear of
  them (LD-7 found it).
- **Evidence.** PLC-1: 0 of 105 places on the hub path open (the hub path walks
  the whole wing); with no roof on the chamber, 16 places fail ("into the
  orrery chamber"). PLC-2 fails with the annex roof at 5.0 m (2.9 m over the
  dais). The wing's routes are unchanged (the wing alone: 22.8 s; the hub path:
  56 beats in 63 s). New shots `hub_annex`, `hub_orrery_dome` and
  `hub_orrery_chamber` (the game's wing; `orrery_islands` and `orrery_chamber`
  show the corridor fixture). Contact sheet: `shots/contact_50_north_wing.jpg`.

## The Keep from the sea (PLC-7)

The maintainer's review of the Prologue: the background "could be filled out
to make the full keep"; the lighthouses "need texture and stone"; "we should
believe there are these connecting walkways and aqueducts". The pieces are in
`levels/keep_vista.gd`, one mesh for each material per structure.

- **Lighthouses.** The five tide watchtowers and the island beacons: a plinth
  with a door towards the Keep, a tapered saltstone shaft with string courses
  and a spiral of lit windows, a corbelled gallery with a brass rail, a glazed
  lantern room with brass mullions, a lead cap and a finial. The watchtowers
  have a lamp.
- **Islands.** Rough rock cliffs (seeded per island), a sea wall at the tide
  line, a curtain wall with round towers, and halls with lit lancets, lead
  roofs and a belfry. The causeways between them are arcaded bridges from wall
  to wall; the far breakwaters are arcades on the sea.
- **Links to the Keep (the Prologue only).** Three two-tier aqueducts with a
  water channel (to the treasury's east wall, to the Orrery chamber, between
  the Broken Quays and the Lantern March), two water gate towers, and two
  covered walkways (to the gallery and to the annex) that go by way of the tide
  watchtowers. The other chapters show the islands and lighthouses only: their
  rooms stand where the Keep stands in the Prologue.
- **The north wing from outside.** Stepped buttresses and lit lancets on the
  annex's and the Orrery chamber's long walls.
- **Evidence.** The smoke check counts nine links, both kinds, none with
  collision; without the links it fails ("0 links"). The watchtowers' lancets
  are counted from each lighthouse (one mesh, not a node per window). Shots
  `keep_vista_west`, `keep_vista_east`, `keep_vista_north`. Contact sheet:
  `shots/contact_51_keep_vista.jpg`.

## PLC-6: deferred

The maintainer deferred the shots in CI (2026-12-09): "there is way too much
lag for this to work". What was measured, for a later attempt:

- A software renderer (Mesa llvmpipe, forced with `LIBGL_ALWAYS_SOFTWARE=1`)
  matches the GPU's shot stats closely: the mean within 1, crush up to 3 points
  higher, on five shots.
- It is slow: about 2.7 minutes a shot at 1280x720 on 8 cores, and about 1.9
  minutes at 640x360. Each shot builds its level again and renders about 28
  frames, so the cost is per shot more than per pixel.
- A shot near the LOOK-3 limit on the GPU (`hub_roof_east`, 19.0% crushed)
  can fail in software. A CI check needs a margin, or GPU runners.

Until then, `make shots --strict` is a local step before each look PR (the
feature template's Evidence list).

## Next

The art round is done. Next: spec 020, SHIP-1 to SHIP-3.
