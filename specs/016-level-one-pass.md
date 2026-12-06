# 016 Level One pass: the Unwritten Ward as a place

**Ask (maintainer, 2026-12-05):** do the same deep review on Level One that
the Prologue got. "Level 1 really feels like a let down: it is simple, no more
difficulty and no adversaries, and just a plain straightforward path. It also
feels really disconnected from the rest of the world and feel of the game: it
is just a straight hall in an open room, not a lot of story and level design
built in." Builds on [009](009-level-design.md), [012](012-story-and-level-pass.md),
[014](014-review-pass.md) and [015](015-the-arc.md).

## What is wrong today (audit, 2026-12-05)

Four lenses, as in 014. Each finding names what the player gets and what the
game must give.

| Lens | What the player gets | What it must be |
| --- | --- | --- |
| Level designer | One strip along `x`, 40 m long and 11 m wide: arrival, three slice steps, archive, gate, sweep, approach, exit. No room, no choice, no return. | A district: a hub with spokes, as in the Prologue (009). Each spoke ends in a puzzle. Routes cross and come back. |
| Level designer | The bot runs it in **12 s** with a longest gap of 1.9 s. The Prologue takes **63 s**. | Harder than the Prologue (LD-11): three ideas per puzzle, a wrong answer that looks right in each, fewer hints. |
| First-time player | No one is there. The "ward sweep" is a timed wall. | Adversaries that use the chapter's rule: the Ward's watch, many eyes, all in the world's slice (015, tier 0). |
| First-time player | The three latches are in a line. The way on is always ahead. | The latches are in three places. The player chooses the order. The map earns its place (LD-12). |
| Art director | Floor slabs, rails and a few blocks under an open sky, with the Keep's generic dressing. | Streets, house fronts, a square, a tower, roofs. Gritty fantasy meets steampunk (the mood board). |
| Narrative designer | Three lines. "A whole district, missing from every map." Nothing says where the Ward is, why it is empty, or why it knows her. | The Ward is at the foot of the Keep: the Bell is on its skyline. Its watch still walks its last night. Doors carry painted-out names, and one carries hers (015: "the district knows her name"). |
| Narrative designer | The Prologue ends in the sea gate's fold. Level One starts on a slab. | She arrives through that fold, on a water stair below the Keep, and sees where she came from. |

## The proposal (the maintainer may veto)

**The Ward.** A district of chart-makers at the foot of the Keep. The
Curator folded it out of the world's slice the night it divided the Bell.
Its streets still stand in the other waters. From inside, the Keep's Bell
tower stands over the roofs. From the Keep, nobody can see the Ward.

**Why an enemy, and why this one.** The Prologue already has the
Lamplighter (tier 2: one enemy that keeps a belief over `w`). LD-11 says the
challenge rises, so Level One cannot have none (015 now says so). The Night
Watch rises by a different axis: not a smarter eye, but many eyes, in the
slice where one latch must be tuned. Its puzzles are solved in view.

**The Night Watch (tier 0, new).** The Ward's watch was folded away with it.
It still walks its rounds, in the world's slice only (w 0 to about 1.3, as
015 says of tier 0). Its lanterns carry the first water's tint. It is many
eyes, not one clever one. It sees what is in its slice and in its lantern's
cone. If it sees Alis, she is returned to her last latch. This changes
015's row for Level One from "none" to "the Night Watch (tier 0)". The
Lamplighter (tier 2) stays the Prologue's and the interlude's.

**The layout.** A hub with three spokes, from a room table as in 009:

| Room | Fiction | Idea | Holds |
| --- | --- | --- | --- |
| `landing` | the water stair where the fold sets her down | arrival | the view of the Keep |
| `square` | the Ward Square, its fountain dry | stealth in the world's slice | the watch's main round; the Chord Tower door |
| `row` | Scriveners' Row: houses with painted-out names | slice + timing | the Familiar latch, in the world's slice, on a watch round |
| `registry` | the Registry, where the Ward kept its rolls | slice + height + spool | the Displacement latch; the map station on a hidden ledge |
| `belfry` | the tuning roofs over the Row | shear + mid-air shift | the Convergence latch behind the baffle |
| `tower` | the Chord Tower, behind the Chord Gate | timing (the sweep) | the ward sweep |
| `approach` | the Unwritten Approach (GAD-3) | spool + shear + mid-air shift | the decoy slabs and the true step |
| `exit` | the fold beneath the Ward | extraction | the Ward's first voice |

The latches are tuned in any order. The Familiar latch is in the world's
slice, so to tune it Alis must stand where the watch can see her: she
watches the round, steps in behind it, tunes, and shifts out.

## Requirements

Ranked: tier 1 first. Each row is closed by its evidence.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| **Tier 1: a place, not a strip** | | | |
| L1-1 | The Ward is built from a room table (`levels/ward_hub.gd`) by the same builder as the Prologue hub: rooms, walls, doorways, stairs, lights. | `tests/level_graph_test.gd`: every room is reachable from `landing`, the exit needs all three latches, no room is a dead end without a reason | verified: `levels/ward_hub.gd` (8 rooms) built by `HubBuilder.build_shell()`, now shared with the Prologue; `_check_ward` in `tests/level_graph_test.gd` (fails if a room is cut off, if the Approach opens without the gate, or if no room has four exits; the square has five). Rooms over a drop (`well`) are lined to the sea, so the drop shows a shaft, not the open sea under the walls. `shots/contact_39_ward_district.jpg`: the shell is bare; the strip's glass and vaults do not fit rooms. The look is L1-9 |
| L1-2 | The three latches are in three different spokes, and each spoke is reachable from the square without the others. | level graph test: each latch's room reachable with no latch tuned | verified: the Row, the Registry and the belfry each hold one latch and open from the square with none tuned (`_check_ward`) |
| L1-3 | The whole chapter, by the bot, from spawn to exit by real keys, takes longer than the Prologue's critical path and holds LD-9's gap limit. | `_test_level_one_whole` logs time and decisions; table in 012 updated | partial: the bot takes **56 s** over 39 decisions and beats (the strip: 12 s, 23); longest gap 6.8 s, inside LD-9's 12 s. The time comes from waits and choices (the Row's watch, the bells, the shutter), not walking. The Prologue's 63 s includes the Orrery's five records, which its exit needs (STO-5). The maintainer chose a fourth required beat (L1-10) over padding; the bot is still 7 s short. The bot knows every answer and every wait is its shortest, so a player's time is far longer; whether to keep the bot's time as the measure is still open |
| **Tier 2: adversaries** | | | |
| L1-4 | The Night Watch: at least three watchmen on rounds that cross the square and the Row, each seeing only the world's slice. Seen in their slice and cone, Alis returns to her last latch. | traversal: seen in the world's slice inside the cone; not seen one band up; not seen behind; the reset keeps tuned latches | verified: three watchmen (`_build_night_watch`: a round of the square, the Row to the Familiar latch and back, the tower's west side), the Index wardens' code with a teal lantern. They see w 0 to 1.3 (`WATCH_W`). Taken, Alis returns to her last latch at `ALIS_W_FLOOR` or above, latches kept, with 2.5 s grace, so the watch cannot take her again on the spot. `_test_night_watch`: seen ahead in the world's slice; not seen at w 1.65, behind, or past the lantern's reach (fails if any of these change) |
| L1-5 | The Familiar latch can only be tuned in the world's slice, on a watch round: tuning it in plain view fails; behind the round it works. | traversal: the wrong answer (tune in view) resets; the right answer (step in behind) tunes | verified: the Familiar latch's band is now w 0.35 to 1.0, out of reach from w 1.65. `_test_night_watch`: shifting down in view, the watch takes her first and the latch stays untuned; behind his back, she tunes it (fails with the old band 0.35 to 1.35, which she could reach unseen). The bot waits for the Row watchman's back on the whole-chapter route |
| L1-10 | When the chord rings (the third latch, in any spoke), the Ward wakes: the way to the Chord Gate is a crossing in the watch's slice, behind its back. Seen there, Alis returns to her last latch. A restart puts the Ward back to sleep. | traversal: before the chord the doors are open; after it a shutter stops her in her own slice, lets her by in the watch's slice unwatched, and a watchman in sight takes her; a restart removes it all | verified: `_wake_the_ward` drops chord shutters in both doors into the tower (solid above w 1.3, like the Row's racks), moves the square watchman to a beat across the tower door, and brings a Registry watchman to the other door. Beats `l1_wake` (at the chord) and `l1_gate` (in the tower, awake). `_test_ward_wakes` fails if the shutter is solid in the watch's slice, open above w 2.6, or if a restart leaves the Ward awake. The bot waits at the shutter for both watchmen's backs (`_cross_chord_shutter`). `shots/contact_44_ward_wakes.jpg`: the shutter is dark; a look item |
| **Tier 3: harder puzzles** | | | |
| L1-6 | Each spoke ends in a puzzle that combines at least two learned ideas, plus the Echo Spool in at least one, with a wrong answer that looks right. | a bot proof and a wrong-answer test per spoke | verified. **The Row** (slice + the watch's timing): fallen racks shut the Familiar latch's alcove in every slice above w 1.3, so she walks in and out where the watch sees, between his turns; waiting at the racks in her own slice looks right and is stopped (`_test_night_watch`, fails if the racks open above the watch's slice). **The Registry** (slice + height + a mid-air shift): a running jump carries about 7.3 m (`JUMP_SPEED` 10, `GRAVITY` 22, `MOVE_SPEED` 7, a 1.45 m drop), so the middle step reached the far floor and the high step was a detour, on the strip too. Now the rolls screen stands over the well's far side below w 4.95 and the lip holds only in w 5 to 8: a plain jump meets the screen; the high step's slice, or a shift up in the air, passes (`_test_registry_no_shortcut`, fails without the screen). The Registry is 2 m wider to hold the lip. **The belfry** (slice + timing, with the Echo Spool): the perch holds above w 4.85 and the wall-to-wall baffle lets her by below 5.35, so she holds one slice, about w 5.1, the whole way across. Two bells swing through it (drift, ±0.8 over 10 s): each holds the slice for 3.0 s a swing, and they ring in turn, the far bell a quarter swing behind, so their windows overlap at each end and the crossing works both ways. The far bell is out of a jump's reach from the landing, the perch out of reach from the near bell. The spool marks the slice to hold. It is not a second Approach: nothing rides and no mid-air shift is needed (a side review found the first version, a shear ride, repeated the Approach; the maintainer chose this). `_test_belfry_wrong_answers`: skipping the near bell, skipping the far bell, holding the latch's slice (the bells swing up into it, the baffle stands there), and jumping late at a bell that still looks solid all end in the pit. Each fails under its mutation (the far bell 1.7 m nearer, the perch 1.7 m lower, the baffle's band from 7.0, no swing). The bot crosses and comes back on the whole-chapter route. `shots/contact_42_ward_belfry.jpg`. The bells are plain slabs: a bell shape that turns ghost with them is a look item. The Spool is required on the Approach; here it helps but is not needed |
| **Tier 4: story and connection** | | | |
| L1-7 | The arrival shows the Keep: from the spawn, the Bell tower stands over the roofs, in the direction she came from. | `_test_ward_sees_the_keep`: the sightline from Alis's eye at the spawn to the Bell clears every roof | verified: the Keep stands across the water to the south, where the fold came from (`_build_ward_skyline`: body, Bell tower, the Bell in an open belfry, a spire, the Rose and lit windows). From the spawn the square's south wall hides the north, so the Keep is behind her and the opening says "Look back". `_test_ward_sees_the_keep`: rays from the spawn to the Bell and from the square to the spire are clear (fails with the Bell at 6 m). `shots/contact_40_ward_keep_and_name.jpg` |
| L1-8 | Story beats follow the rooms (as STO-2): one beat on entering each spoke, one on the first watchman seen, and the name on the door. No beat tells the player to do something already done. | traversal: the beats fire in room order on the bot's route | verified: beats on entering the square (the watch), the Row, the Registry and the belfry, and at her door in the alcove: five Row doors have their names painted out; the one behind the racks says A. COXWELL. The opening fires on her first shift, as in the Prologue (STO-1), so the square's beat is not held back. `_test_level_one_whole` checks the order: `l1_open, l1_watch, l1_row, l1_name, l1_latch1, l1_registry, l1_belfry, l1_wake, l1_gate` |
| **Tier 5: the look** | | | |
| L1-9 | Streets read as streets: house fronts with doors and windows along the Row, a dry fountain in the square, the tower over the gate, the Registry's dome. | `make shots`: `ward_square`, `ward_row`, `ward_registry`, `ward_arrival`; a contact sheet | partial: the hub's wall relief now dresses the Ward (`build_relief`); the strip's arches stand under the fractured crowns, so the crowns no longer float; a dry fountain (solid basin) in the square; the Row's house fronts (upper windows, one in three lit, shutters, eaves, two lanterns); the Chord Tower's belfry stage, spire and the Ward's bell; shelves of rolls in the Registry; the rolls screen is tinted apart from the walls, so it reads as a thing, not a wall. `shots/contact_41_ward_look.jpg` (strip against district). The water stair has warm lanterns either side of its door, mooring posts, and the district's name plaque painted out like the Row's doors (`shots/contact_43_ward_arrival.jpg`). Still to do: the strip had more warmth (stained glass, candlelit vaults) than the district has; no roofs over the Row; no Registry dome |
| L1-11 | The adversaries fit the mood board (gritty fantasy meets steampunk) and read as people, not primitives: the Night Watch, the Index wardens and the Prologue's Lamplighter. Each kind has its own silhouette. | captures of each figure, close and as a ghost; a contact sheet | verified: `levels/figures.gd` builds every figure from the fittings' lathe and sweep (ADR 0013): an oilcloth greatcoat with a shoulder cape, a placket, a belt and a bandolier with brass vial caps; boots, gloves and a leather mask; brass goggles whose lenses glow in the lantern's color, so a player reads where a figure looks. The watch wears wide-brimmed hats and carries pikes and hooded lanterns; the wardens wear brass helms; the Lamplighter wears a deep rounded cowl with a tail down its back and holds its lantern forward on a pole. The first cowl was a tall point and read like a capirote; it was replaced before commit. Out of slice, the cloth and leather turn to teal glass as before. `shots/contact_45_adversaries.jpg`. Still placeholder: no walk animation; the figures glide |

## Order of work

Small, playable steps. Each step ends with `make test` green.

1. The room table and the shell (L1-1, L1-2). The existing puzzle pieces move
   into their rooms. The bot's whole-chapter route moves with them.
2. The Night Watch (L1-4, L1-5).
3. The spoke puzzles (L1-6), then the time and gap table (L1-3).
4. The arrival and the story (L1-7, L1-8).
5. The look (L1-9), with captures.
