# 018 Full-length chapters: each act after the safe room

**Ask (maintainer, 2026-12-07):** "I want this to be as if it were a full
length game. Take that into account and make sure it is all well developed."
The yardstick (spec 017, SIX-18): each chapter beats the one before on the
bot's whole-run time and on required content, with new rooms and beats, not
waits.

## Where the chapters stand (2026-12-07)

The bot plays each chapter with perfect answers (`_report_decision_gaps`):

| Chapter | Bot time | Beats |
| --- | --- | --- |
| Prologue | 63 s | - |
| Level One | 56 s (73 s after FUL-2) | 38 (47) |
| Level Two | 28 s (92 s after FUL-3) | 39 (73) |
| Level Three | 26 s | 21 |

The curve falls. The cause is the same in each chapter: GAD-2 says a tool is
met in a safe room, *then tested in a puzzle*, *then combined with an earlier
one*. Each chapter stops after its safe room. The missing acts are the
missing length.

## The rule for a full chapter

A chapter has three acts:

1. **Arrival:** the new place, its threat, its story beat.
2. **The safe room:** the new tool is the only answer, and nothing kills.
3. **The proving:** the new tool in a real puzzle, combined with an earlier
   tool, where the chapter's enemy can see. It ends the chapter and takes her
   on toward the next place, so the route stays one route.

## Requirements

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| FUL-1 | The bot's whole-run time climbs: Prologue < Level One < Level Two < Level Three, with at least 5 s between each. (Perfect play: a first-time player takes far longer. The margin keeps each act real, not padded.) | `_test_chapters_grow_longer` in `tests/traversal_test.gd` (times from each whole run) | partial: the Prologue (63 s) < Level One (73 s, was 56). `_test_chapters_grow_longer` checks the chapters in `FUL_CHAPTERS`, which grows as each act lands; it failed at 68 s before bracket two swung |
| FUL-2 | **Level One, Act III: the Lamp-walk.** The Unwritten Approach no longer ends the chapter; its exit floor leads onto the Ward's sea wall. A gate bars the lamp-walk in every water but the world's, so she passes it only in the watch's slice, behind the Lamp-walk watchman's back. Beyond it the sea has taken the wall. Two lamp brackets cross the breach, and they are *unwritten*: no ghost shows them out of their slice. The Spool holds one bracket's slice in amber; the other she reads on the w gauge and remembers. A Prism pulse shows both for a moment. A written slab off the breach is the wrong answer that looks right. The chapter ends at the Lamp-walk post, over the stair down to the pier. | traversal: the bot's route; the gate refuses her above w 0.95; each bracket out of jump reach of the step before it (no skip); without the Spool, bracket two is invisible from bracket one; the decoy drops her back to the latch | verified: `_build_lamp_walk` in `main.gd`; the bot's route (`_lamp_walk_route`, 47 beats). `_test_lamp_walk_gate` (fails if the gate opens in the watch's slice), `_test_lamp_walk_unwritten` (fails if the brackets are written), `_test_lamp_walk_no_skip` (fails with bracket two 2.6 m nearer), `_test_lamp_walk_coping_watched` (fails with the coping out of the watch's slice). Bracket two swings through w (0.9 over 8 s): the Spool's amber says when to jump. The coping is a catch, not a fall. `SliceBlock.unwritten` is new: no ghost out of its slice unless spooled or under a Prism pulse |
| FUL-3 | **Level Two, Act III** tests the Anchor and the Chalk in one real puzzle each, and combines them with the Spool, under the kites. | traversal per puzzle, mutation-checked | verified: **the Tide Stair** (`_build_tide_stair`). The plinth lights the beacon (no longer the end); the east wall opens in high slices. The sluice flight: plank in w 1 to 2, grate in 0.6 to 2.6, and she arrives with both sticks spent (lift stair A). The tide shelf drifts: chalk it, mark it, drop for the seal, recall (a bare mark lands on nothing). The outer stair under the Stair kite to the sea door. Tests: `_test_tide_stair_lighting`, `_test_tide_flight` (fails with the grate out of the plank's slices), `_test_tide_shelf_mark` (fails if the shelf does not drift, or the shaft is shallow), `_test_sea_door` (fails if it opens without the seal); the bot's route (`_tide_stair_route`). Two chalk fixes found here: V lifts a mark seen through a ghost (fails the route without it); chalk takes the block she stands on, but not a ghost she sinks through (both mutation-checked). **The Wreckers' Loft** (`_build_wreckers_loft`): north of the isle, the beacon's lens on a mooring post in an open yard; the plinth lights only with wick and lens. Two kites sweep the low and high slices (together every slice); four kite racks, roofs 3.6 m square, hide her. `_test_loft_cover` (fails with a 3 m roof: the lowest kite's ray slips under); the bot crosses rack to rack unmarked (`_wreckers_loft_route`, which reads each kite's slice). The deck's dash now also waits for a clear sky and time before the keeper turns. **The surge**, the chapter's climax (`_build_tide_surge`): through the sea door the tide rises through w from her first float on, drowning every slice below it (back to the door). Five floats climb through w, a shift in each hop; the inner gate frees when the water reaches w 5 *and* she has pulled the tether pin on a side ledge, a detour against the tide. The slice gauge shows the flooded slices. `_test_surge` (fails without the pin rule, without the drowning, or with float three in reach of float one's slices). LD-9's gap rule caught the first version's idle wait for the water: the pin replaced it. **The flooded stacks:** the gate lets the water down into the stacks and it climbs again from w 2. Shelf B stands only in drowned slices, so she chalks it from shelf A; both sticks are spent by then, so she must lift the tide shelf's mark and carry a stick in (the bot does). `_test_stacks_no_skip` (fails with the floor 4.5 m nearer). **The reading room** (`READING_CASES`): above the water, the Index archivist walks the north side in every slice; four bookcases, each in its own band, screen the south walk, so a shift between cases drops her cover; then the fold's slice at the door. `_test_reading_room` (fails with narrow cases, or cases in every slice). **Verified length:** Level Two 92 s, 73 beats (was 28 s, 39); `FUL_CHAPTERS` now holds Level Two. Look-pass items: the surge gate is a flat red panel; the Index rooms are open to the sky; the cases are plain boxes |
| FUL-4 | **Level Three, Act III** tests the Lure and the Rotor in one real puzzle each, and combines them with the Chalk, where a warden can see. | traversal per puzzle, mutation-checked | partial: the archive key now opens the **east door** (the fold moves to the act's end); past it a fall or a warden returns her to the door, not to the start. **The Turning Gallery** (`_build_turning_gallery`): a chasm too wide to jump; a cradle carries a 9.6 m bridge through 4D (`_add_block_cradle`, `SliceBlock.move_to`). Only K then Z sets it across, in w 4; every other order of up to three turns leaves it out of every reachable slice or out of the narrow gallery (found by a brute-force search; the pivot must sit at w 4). The warden at the far post watches the bridge's slice: chalk it, cross in another. `_test_turning_gallery` (fails with the pivot at w 3.5, or the warden in another slice). **The Sounding Choir** (`_build_sounding_choir`): two phase screens, each open only in the slice of the warden posted behind it. One lure, thrown from the top of the high warden's band, sinks through his slices (0 to 6 s) and then the low warden's (4 to 8 s): she crosses screen A at once and shifts down to cross B inside the overlap. `_test_sounding_choir` (fails with either warden out of its screen's gap). A warden in Act III returns her to the east door ("spotted you"). **Still short:** Level Three 45 s, against 97 s needed |
| FUL-5 | Each new act has its story beat, its place on the route (it leads to the next chapter's arrival) and a capture. | beat in `main.gd`; capture viewpoint in `tools/capture.gd` | partial: Level One: beat `l1_lampwalk` (at the checkpoint past the gate; the Farshore tide beacon of the Lantern March stands beside the post, the first of the causeway's beacons), captures `ward_lamp_walk` and `ward_lamp_breach`. The gate reads as a flat dark wall: for the look pass (SIX-15); Level Two: beats `l2_lit`, `l2_seal`, `l2_loft`, `l2_surge`, `l2_stacks`, `l2_reading`; captures `saltbreak_tide_stair`, `saltbreak_wreckers_loft`, `index_surge`, `index_stacks`, `index_reading_room` (the grate also reads as a flat dark-red panel) |
| FUL-6 | **A first-use drill for every tool** (maintainer, 2026-12-07: "if we rely on the tool there should be a quick use example when you get it to make sure they understand"). Where she earns a tool, a small object at hand shows what it does, and the HUD gives a step-by-step "TRY IT" until she has used it once: Spool (Level One's water stair: find the ink stone's slice, T, shift away, it glows amber), Anchor (the Saltbreak pier: C, walk, X; this recall is free), Chalk (beside its case: V on a ghost plank, walk on it, V to lift), Lure and Rotor (the Index's arrival), and the Prism (the Prologue, if it lacks one). Nothing there can hurt her. The drill does not block the way, but its prompt stays until it is done. | traversal: the bot does each drill; each drill's steps are checked in order and the prompt clears only when done; unit: every tool in `TOOLS_BY_STAGE` has a drill | partial: the drill system (`_start_tool_drill`, `_update_tool_drill`, the panel's TRY IT line) and **the Spool's drill** on Level One's landing: an ink stone in the paving, solid only in w 3.2 to 4.0. `_test_spool_drill` (fails if the TRY IT line is dropped); the bot does it on arrival; capture `ward_spool_drill`. **The Anchor's drill** on the Saltbreak pier (C, walk 4 m, X; the recall is given back) and **the Chalk's drill** beside its case (V on a slab in w 6.6 to 7.4, stand on it, V lifts it); the bot does both (`_anchor_drill_route`, `_chalk_drill_route`). **The Lure's drill** (throw, watch it sink out of her slice, follow it down; the lure is given back) and **the Rotor's drill** (a practice cradle: Z sends a brass marker from east into far; find it; four turns bring it home) at the Index's arrival, in turn (`tool_drill_queue`). To do: a check of the Prologue's Prism; the unit test that every tool has a drill |

## Build order

1. FUL-2 and FUL-1's test (Level One over the Prologue).
2. FUL-3 (Level Two over Level One).
3. FUL-4 (Level Three over Level Two).
4. FUL-5 across all three, then a capture review.
5. FUL-6 drills, tool by tool, as each chapter's act lands (the Spool first).

Builds on [013](013-gadgets.md), [015](015-the-arc.md) and
[017](017-six-lens-review.md).
