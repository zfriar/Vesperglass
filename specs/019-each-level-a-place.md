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
| PLC-1 | Each chapter declares its open air (`OPEN_AIR` in main.gd). Everywhere the bot stands in a whole-chapter run, outside those zones, a ray up from her head meets solid architecture within 16 m. | `_check_roofed` in each whole-chapter run, mutation-checked | Level Three verified; Levels Two and One and the Prologue proposed |
| PLC-2 | A roof never stops a jump the level asks for: each hall's springing line is at least a jump, a head and slack (4.46 m) over the highest place she can climb to in it. | `_test_index_nave_clearance`, mutation-checked | verified (Level Three) |
| PLC-3 | Each level has its own character and shares the keep's masonry. | contact sheet against the mood board, per level | Level Three verified; others proposed |
| PLC-4 | Gates, locks and reliquaries are oxblood enamel set in worn brass: a frame, mullions, rivets and a Fourfold boss, shown only while the gate is solid. | `enamel_gate_frame` count in `_test_index_nave_clearance`; captures | Level Three verified; others proposed |
| PLC-5 | `make shots` passes `--strict` (no LOOK-3 failure) at the end of each level's pass. | `tools/shot_stats.py --strict` | Level Three verified; the Prologue (3 shots) and Level One (1 shot) proposed |
| PLC-6 | The shots run in CI, so a dark or broken look blocks a PR. | a CI job that renders the shots (Compatibility under a virtual display) | proposed |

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
  53 beats in 98 s. Contact sheet: `shots/art_l3_contact.jpg` (not committed;
  see HANDOFF).

## Next

1. **Level Two, the Saltbreak Causeway.** Open air is right on the causeway,
   the isle and the loft. Its Index rooms (the surge, the stacks, the reading
   room) become the Index's sea entrance, in the nave's masonry. The sea door
   is the place where the outside meets the Index. Frame its gates.
2. **Level One, the Unwritten Ward.** The square and the Row are streets; the
   Registry, the belfry and the tower need roofs. Fix `ward_lamp_walk`.
3. **The Prologue.** Fix the three hall shots. Frame its gates, except the
   treasury's thread curtain.
4. PLC-6, the shots in CI.
