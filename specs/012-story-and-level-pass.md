# 012 Story and level pass: why she falls in, and a Keep worth the climb

**Ask (maintainer, 2026-12-03):** after the relief PR, run story and level-design
passes "to make sure it is really immersive and fun". Work out the entrance (why
Alis falls into the Keep), then do lots of tightening, maybe harder puzzles, and
more interesting levels. The concept is strong, so this is polish, not a
rethink. Builds on [009](009-level-design.md) (the hub) and [010](010-sellable-prologue.md).

## What is wrong today (audit, 2026-12-04)

The hub replaced the straight corridor, but the story still follows the corridor:

| Where | What the player gets | What the hub actually does |
| --- | --- | --- |
| `p_open`, 3.5 s in, on the roof | "The vault is east of the gallery... The partition ahead is a wall in one slice" | The first obstacle is the tide-glass pane in the clerestory; the vault is east of the Chart Hall |
| `p_wing`, fires at `z > 20` | "You're off the route" | A corridor coordinate; in the hub the Orrery Wing is **required** (009, decision 3) |
| `p_heart` | "You have it. Now the seals" | The vault opens only after both seals: the Heart comes after them |
| `p_seals` | "Two seals. Get to the fold" | The Heart is still in the vault |
| Heart pickup notice | "Find both resonance seals and wake the extraction fold" | Both seals are already held |

And nothing says why Alis is on a roof at all, how she got there, or why a pane
of glass is the way in rather than a door.

## The entrance (proposal; maintainer may veto)

Vesperglass Keep was built against thieves who walk in three dimensions: every
door is barred, every lock is a wall that is continuous in every slice the
builders could imagine. That is the whole reason the masked client hired Alis,
and the reason she comes in from the top. The client's skiff put her on the sea
stack; she climbed the Bell tower's outside on the client's line and stands on
the clerestory roof above the surveyors' gallery. The roof stair's door is
barred. One pane of the clerestory is tide-glass, solid only in the slice she
stands in. She steps sideways, the pane she was leaning on is no longer there,
and she falls into the Keep.

So the first shift is the way in, the first beat says why it is her, and the
first fall is the first time the Keep is entered by someone it was not built
against. All of it is shown, not briefed: the radio says why in two short
lines, the barred door and the grapnel line say the rest.

## Requirements

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| STO-1 | The opening says why: starting on the roof, no later than the first shift (a quick player hears it through the fall), the client's radio says that the Keep is barred to anyone in three dimensions, and Alis answers that she is not; no line names a room or obstacle she cannot see from the roof. | `tests/traversal_test.gd` critical path: the opening is the first beat, ahead of the first shift, and says "three dimensions" | verified (fails if the opening waits its 3.5 s: on main, the bot shifted first and heard it after the fall) |
| STO-2 | Every Prologue radio beat agrees with the hub's gates: beats fire on entering named hub rooms or on gate events, never on corridor coordinates, and none tells the player to do something already done or not yet possible. | traversal critical path: the beats fire in the expected order, each after its precondition (seals before the vault beat, the Heart before the escape beat) | verified on two orders: the bot's (`p_open, p_shift, p_inside, p_wing, p_seals, p_heart, p_way_out, p_tide`; fails if the seals beat fires at one seal) and the Heart before the Orrery (`_test_story_follows_any_order`: Alis says the wing is the key, `p_way_shut`, and only solving the Orrery gives `p_way_out`; fails if the Heart always sends her to the sea gate) |
| STO-3 | Notices agree with the hub's order: what shows when the Heart is taken (its ward's notice) sends Alis to the sea gate only once the Orrery has woken the tide engine, and says the tide engine is still warded otherwise. | traversal critical path: the notice on screen after the Heart, and no corridor-era notice in the field log; `_test_story_follows_any_order`: what the opened ward shows with the Orrery unsolved | verified (fails if the ward shows its old notice, and if the old "Find both resonance seals" notice returns) |
| STO-4 | The entrance is shown: from the roof start, Alis can see how she got there (the client's line over the parapet and the skiff's light on the tide) and why not a door (the roof stair's door, visibly barred). | captures `hub_roof_door` and `hub_roof_climb` (both new), `hub_roof_arrival` and `hub_roof_east`: `shots/contact_19_entrance_shown.jpg`. `_test_entrance_shown` reads what the builder publishes (`main.hub_entrance`): the line crosses the parapet above the sill and in a crenel, and reaches the tide; the lantern is more than 20 m offshore; the sightline from Alis's eye at the spawn to the lantern clears the parapet through a crenel; at least four bars span the door; a ray finds the door shut | verified (fails if the line goes through a merlon or the sill, if it stops short of the tide, if the skiff sits where the first build put it (hidden by the parapet from the spawn), and if the bars go. The skiff is about 89 m out, through the crenel in front of the spawn, because the parapet hides the sea for the first ~43 m from Alis's eye. The turret is at the walk's west end, so the east view keeps the Bell and the Rose. The lantern is emissive, not a light, so the sea mesh gets no extra pass. Everything but the skiff merges into the roof's draws) |
| STO-5 | The HUD tells the truth about the Prologue's exit: in the hub it says `EXIT  OPEN` only when the sea gate can be reached (both seals, the Heart and the Orrery awake), and `EXIT  WARDED` when only the Orrery is missing. | `_test_story_follows_any_order`: the HUD text with the Heart taken before the Orrery, and after the Orrery wakes | verified (fails with the old rule, which said `OPEN` once the seals and the Heart were taken) |
| STO-6 | The first record shows that the Orrery listens, without telling the player what to do: each record read turns the tesseract faster and lights it more (a stage of five), with a pulse and a note; the read lectern keeps a lamp lit, so the dark ones are the unread ones; Alis says once that the orrery moved. | `tests/demo_smoke.gd` `_check_orrery_answers_records`: turn rate and glow rise after one record, the pulse fires, only the read lectern is lit; the critical path hears `p_record` after `p_wing` | verified (fails if the wake does not change with records read). Capture of the lit lecterns still to do (`make shots` needs a window) |
| LD-9 | Tightening: on the bot's critical path, no stretch longer than 12 s passes without a decision (a shift starting, a take-off, a drop that lasts, a pickup or record read) or a story beat. | `_test_hub_critical_path` logs every decision by frame (`decision_probe`) and fails on any gap over `LD9_MAX_GAP`; the route log prints the six longest (`LD9_TRACE=1` prints them all) | verified (fails at a 4 s limit: the longest gap is 4.3 s, on the Orrery dais waiting for the tide stone. 49 decisions and beats in 55 s. "A choice of exit" is not logged: the bot never chooses) |
| LD-10 | Harder puzzles: each spoke ends in one puzzle that combines two learned ideas and has a wrong answer that looks right; first attempts fail safely (LD-6). | per-puzzle bot proof plus a mutation that takes the obvious wrong route; playtest note | verified: **the vault** is done (the treasury curtain, drift + mid-air shift). The bot crosses it on the critical path (`_cross_treasury_curtain`); `_test_treasury_wrong_answers` proves the Heart's slice walked meets the curtain, under its band on foot drops to the undertide and back with the seals kept, and the right answer still works after. Fails if the curtain's band leaves the Heart's slice. Captures `hub_vault`, `hub_treasury_low`: `shots/contact_20_treasury_curtain.jpg`. **The Bell** is done (the ringer's corbel, hypersphere + mid-air shift): the seal hangs on a corbel over the north wall that holds only in the Throat's narrow slices (w 6.6 to 7.5). From any section that exists with it, a jump falls short; the full section lifts Alis high enough, if she shifts to the corbel's slice in the air. `tests/demo_smoke.gd` `_check_bell_corbel` proves both by arithmetic (fails if the band reaches the Throat's wide slices, or the corbel drops); `_test_bell_corbel_wrong`: from the corbel's slice the jump falls short and nothing is lost, then the right answer reaches the seal (fails if the corbel drops); the bot takes it on the critical path (`_bell_corbel_jump`). A lamp lights the seal so the goal is seen from the loft. `shots/contact_31_bell_corbel.jpg`. **The Orrery Wing** is done (span two on the tide, shear + drift): span two still slides toward the chamber as Alis descends, but its band (2.0 to 7.4) drifts 1.0 either way over 10 s, so its foot, where it reaches the chamber, moves with the tide and is never at the bottom of w. Descending all the way, as span one and the old inscription taught, drops her through it, and the wing returns her to island two; she boards at low tide (the back end meets the island only within the meter) and descends with the foot. `tests/demo_smoke.gd` `_check_span_two`, over a whole tide: the bottom of w never holds (fails if the band reaches down), boarding exists, the foot always reaches the chamber, the tide alone cannot carry her, and no still slice serves every tide (fails without the drift); `_test_span_two_wrong` (descend all the way: through and back to island two; then the right answer); the bot takes it on the critical path. The grind now falls away rather than stopping after span one, since span two grinds faintly on its own tide (AUD-4). `shots/contact_32_span_two_tide.jpg`. Every spoke now ends in a two-idea puzzle with a wrong answer that looks right. No playtest yet |
| LD-11 | The challenge rises: every chapter after the Prologue is harder than the one before, by more ideas combined per puzzle, more wrong answers that look right, and fewer hints. The game is not easy to beat (maintainer, 2026-12-04). | per-chapter table in this spec: ideas per puzzle, decoys, hints; bot route counts per chapter; playtest times rise chapter to chapter | partial: Level Two's undertide, a free all-w way under the Fourfold Helix, is now a tide walk (two ideas: a midair shift between alternating bands at every crossing, and following the tide that carries all four). `tests/demo_smoke.gd` `_check_tide_walk`: neighbors never share a slice at any point of the tide, each crossing leaves airtime for the shift, and same-band walks are out of jump reach with the capsule's ledge slack (fails if the walks go all-w, or walk two goes back to its old height); bot: `_test_undertide_tide_walk` (the route) and `_test_undertide_tide_moves` (standing still loses the walk; fails without drift); `shots/contact_28_undertide_tide_walk.jpg`. **Level Two's three-idea room, the tide sluice:** the gangway (once solid in every slice) and the lip now ride one tide (+-2.4 w over 11 s), so a Phase Anchor mark holds ground only when the tide brings the gangway back to the mark's slice; spooling that slice shows the gangway amber from the cistern when it is. Anchor, tide and spool at once. A recall on the wrong tide drops Alis into the sea, and the wick (secured only on high ground) sinks back. `_test_sluice_cistern` (spool, wait for the tide, recall), `_test_sluice_cistern_wrong_tide` (fails if the gangway stops drifting, or if the wick survives the fall), `_test_sluice_wheel`. The per-chapter table is below. **Whole-chapter bot runs** (`_test_level_one_whole`, `_test_level_two_whole`, `_test_level_three_whole`): spawn to exit by real keys, each logging its decisions (LD-9's probe) and held to LD-9's gap limit; the counts are in the table below. Level Two's run is also the first bot proof of the Fourfold Helix (fails if a span's band moves). **Finding:** Level Three is walked in one slice (w 2.2) that no maze warden sees, so its wardens never engage: 16 decisions, no jumps, a 6.1 s walk. The hardest chapter must not be the easiest walk. **Fixed: each warden guards a way on.** The gaps into the North and Lower wardens' rooms are phase screens open only in that warden's slice (the baffles in the gaps out already close the same slices, so she leaves them again). Gap one: the North warden patrols past it, so she crosses on its turned back. Gap three: the Lower warden now stands its post facing the gap, so she casts the Seam Echo (moved into the room before) in its slice from behind the wall; cast from the slice she travels in, the warden ignores it and sees her (the wrong answer that looks right). The Lure bay is the third and deepest. Found on the way: patrolling wardens froze 0.1 m short of their first turn (the arrival test was stricter than the movement cutoff) and faced one way for the rest of the chapter; posted wardens never turned back after a distraction. Both fixed. `tests/demo_smoke.gd`: each screen opens only inside its warden's slice (fails if a screen opens wider); `_test_index_gaps_wrong`: a patrol walks both ways (fails with the old arrival test), crossing gap one in view is seen, the Echo cast at w 2.2 is ignored (fails if the Echo ignores slices), cast at w 6.4 lets her through, and the posted warden faces its gap again after (fails without the return); `shots/contact_30_index_gap_screens.jpg`. Still to do: playtest times per chapter |
| LD-12 | Maps are earned: the full chart is not near any spawn. In the Prologue the station may stay easy to find; in later chapters it is hidden (another slice, a side route, behind a puzzle), and until then the map shows only explored space. | a test that each chapter's station is more than 15 m and at least one decision from the spawn (Prologue exempt), and that the map before download holds only explored cells | verified: `MAP_STATIONS` in `main.gd`. Level One's station is on a surveyor's ledge off the archive's north side that exists only in w 0.8-2.6 (a jump up, in the right slice); Level Two's is in the sealed Sluice Cistern (the chart comes after the drop); Level Three's in a dead-end corner of the Index's last maze bay. A station is in reach only beside it at its own level. `tests/demo_smoke.gd` `_check_hidden_chart` per chapter: more than 15 m from the spawn, out of reach from it, out of reach from below, and no station cell in the chart before download (fails if Level Two's station goes back by the spawn); `_test_hidden_charts` proves each is reachable as intended and downloads. **The chart redrawn** (`tactical_map.gd`): stained vellum in a walnut-and-brass case; this slice in iron-gall ink, other slices in red-ocher dashes; unwalked ground hatched; a compass rose and a jewel-glass marker for Alis; a block seen cell by cell inks only its true edges. `shots/contact_27_field_chart.jpg` (before and after). The Prologue keeps its station by the spawn |

## What LD-9 found (2026-12-04)

The bot finishes the hub in **55 s** and never goes more than **4.3 s**
without a decision: there are no dead stretches to cut. The 8-15 minute
target (M6) is a human's time, so it can only come from thinking, not
walking. Every puzzle on the path is solved by its first idea, and the bot
never backtracks. So the next lever is LD-10, not more tightening: harder
puzzles that make a player stop, try the wrong answer and see why. The LD-9
gate stays on so harder puzzles do not bring in long walks.

After LD-10 (2026-12-05) the bot takes **63 s** over 53 decisions and beats;
the longest gap is **7.0 s**, from the landing in the Chart Hall to the shift
under the treasury curtain's band, still inside the 12 s gate.

## The treasury curtain (LD-10, the vault)

A landing inside the door; beyond it the floor is real only in the Heart's
slices (w 3.9 to 8). A crimson curtain spans the room; its band, 3.0 to 6.0,
drifts 0.8 either way over 9 s, so it always reaches above the floor's lowest
slice and no single slice lets Alis walk through.

- *The answer that looks right:* the Heart is plainly behind the curtain, so
  shift to its slice and walk in. The curtain is solid there at every tide.
- *The second guess:* shift under the curtain and walk. There is no floor:
  she drops into the undertide and is put back on the landing, holding
  everything.
- *The answer:* jump from below the curtain's band and shift up in the air
  once past it, so the floor is there when she lands. At the curtain's high
  tide the shift is a tap; at its low tide it is most of the jump. Reading
  the drift (the Prism shows the band) makes it easier.

Ideas combined: drift (the Orrery's tide stone) and the mid-air shift
(calibration's stair B).

## The ringer's corbel (LD-10, the Bell)

The Bell's seal no longer crowns the Throat. It hangs on the ringer's corbel
over the loft's north wall, 12.6 m up, which holds only in w 6.6 to 7.5: the
Throat's narrow slices, where its section is small.

- *The answer that looks right:* shift to the corbel's slice, where it and the
  seal are solid, climb what is there of the Throat and jump. The section is
  too small: the best jump reaches 12.5 m, and she lands back in the loft.
- *The answer:* climb a small section, shift toward w 4 so the Throat grows
  under her and lifts her to 11 m, then jump and shift to the corbel's slice
  in the air. Pre-shifting partway (w 4.8) shortens the shift.

Ideas combined: the hypersphere's section (the inscription: "a slice is not a
shrinking") and the mid-air shift. The arithmetic is in the smoke test.

## Span two on the tide (LD-10, the Orrery Wing)

The wing's last crossing taught the shear ride backwards ("tilted the other
way, it meets you when you descend"). Now span two also rides a tide: its
band drifts, so its foot (the slice where it reaches the chamber) moves.

- *The answer that looks right:* descend all the way, as span one taught.
  The foot is never at the bottom of w; she drops through into the tide and
  the wing returns her to island two.
- *The answer:* board at low tide, when the back end meets the island within
  the meter, then descend with the foot and step off when the far end meets
  the chamber. The island's inscription: "it meets you as you descend. It
  does not wait."

Ideas combined: drift (the tide stone: "the tide keeps no still slice") and
shear (span one).

## Order of work

1. **STO-1..3: the script follows the hub** (this PR). Rewrite the Prologue
   beats for the hub's order, trigger them by room, fix the Heart notice, and
   prove the order on the bot's critical path.
2. **STO-4: the entrance is shown.** The grapnel line, the skiff light and the
   barred roof door, judged by captures.
3. **LD-9: measure, then tighten** (done). No gap over 4.3 s; see above.
4. **LD-10: harder puzzles,** one spoke at a time, starting with the vault.

## Grill (self-review before building)

- *Does a first-time player know what to do on the roof?* The two radio lines
  say why; the hatch hint (two lines) says how, only once she stands at the
  pane. PRO-2 still bounds notices before the first shift to two lines.
- *Could the beats fire out of order?* They are keyed to rooms and gate events
  and checked on the bot's route. The Orrery and the seals can come in either
  order, so their lines must read right either way.
- *Does the client contradict the level?* The client calling the Orrery Wing
  "not on my plans" is kept on purpose: the escape needs it, so the client's
  plans are wrong. It foreshadows the ledger ("Engaged: one witness").
- *Smallest version that can be judged:* the rewritten beats with the order
  test. The barred door and the grapnel are the next PR, judged by captures.
- *Out of scope:* voice audio (subtitles only), the Level One to Three
  chapters, the warden's lines.

## LD-11: how hard each chapter is (2026-12-04)

Counted from the design, puzzle by puzzle: *ideas* are the distinct 4D moves a
puzzle needs at once; *wrong answers* are the ones that look right and fail
safely; *hints* are the notices and props that say how to solve it, not just
that something is there.

| Chapter | Hardest puzzle (ideas) | Wrong answers that look right | Hints | Tools |
| --- | --- | --- | --- | --- |
| Prologue (hub) | treasury curtain: shift and drift (2) | the curtain's slices that drop into the undertide, the wall above them | many: every room has a hint notice; the map station is by the spawn | Seamfinder, Prism |
| Level One | the Unwritten Approach: spool, shear ride, midair shift (3) | the solid decoy slab ahead | latch notices; the chart is on a ledge in low slices | + Echo Spool |
| Level Two | the tide sluice: anchor, tide and spool (3); then the tide walk (2), the gallery's chalk and portcullis (2) and the beacon stair's chalk and shear (2) | a recall on the wrong tide; stair B on the stair spot; the tide walks' neighboring slices | fewer: the cistern hint, a chalk notice; the chart is in the sealed cistern | + Phase Anchor, Fold Chalk |
| Level Three | the rotor cradle: two plane turns in order, reasoned from a plaque, then a search through slices for the key (3); the gap screens: each warden faced in its own slice, by timing, the Seam Echo and the Lure (2 each) | the Lure thrown from below the warden's band; the right turns in the wrong order; the Echo cast from the slice she travels in | least: a plaque, no verdicts; the chart in a dead-end corner | + Hypersphere Lure, Rotor Gauntlet |

Whole-chapter bot runs (spawn to exit, the bot's route, `make test`):

| Chapter | Bot time | Decisions and beats | Shifts | Jumps | Longest gap |
| --- | --- | --- | --- | --- | --- |
| Level One (the strip) | 12 s | 23 | 10 | 6 | 1.9 s |
| Level One (the district, 016, with the watch) | 40 s | 28 | 12 | 9 | 7.5 s |
| Level Two | 25 s | 37 | 17 | 13 | 4.1 s |
| Level Three | 22 s | 16 | 8 | 0 | 6.1 s |
| Level Three, gap screens | 26 s | 21 | 13 | 0 | 5.2 s |

A decision count is not difficulty, but a falling one with no jumps in the
last chapter said its maze asked little: one slice clear of every warden's band
carried Alis through it. With the gap screens every warden must be faced in
its own slice (patrol timing, the Echo, the Lure); the count is still a floor,
since the bot never waits wrongly or retries.

The curve rises in ideas per puzzle (2, 3, 3, 3) and in rooms that need
them (1, 1, 4, 3 plus the wardens), and falls in hints. Level Two is now
both broad and deep (chalk on a tide walk could not work: chalk is found
after the undertide).

