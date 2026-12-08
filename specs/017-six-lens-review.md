# 017 Six-lens review: Level One, then Level Two

**Ask (maintainer, 2026-12-07):** "do a deep dive on level one with all of the
reviewers separately (art, level design, story, challenge, physics,
gameplay)", then "triage and fix everything to make this an increasingly hard
game". After Level One, do Level Two: "there is no real new challenge there
nor is it connected to the story. I think there should be new types of
monsters that fly and maybe use A* or another rapid search. It also should
really feel like we are going through all of these and the locations are
connected and there is continuity in the story."

Six reviewers read the code and the same 16 captures, each through one lens.
A finding that two or more lenses found ranks higher. Builds on
[014](014-review-pass.md), [015](015-the-arc.md) and [016](016-level-one-pass.md).

## What the review found (2026-12-07)

| Lens | Main finding |
| --- | --- |
| Level design, challenge, gameplay | The reticle prints the exact w band and shift for anything she aims at, in every chapter. It solves every slice puzzle, points at the wrong answer on the racks and the baffle, and makes the Prism and the Spool useless. |
| Challenge, gameplay | The watch catches on the frame it sees her, with no warning, no sound and no shared alarm. It is less clever than the Prologue's Lamplighter, and a player cannot read it. |
| Level design, challenge | The bot is in the watch's slice for about 3 s a run. The Registry crossing can be skipped through the tower door. The belfry is crossed twice. |
| Physics | A jump, then a shift in the air, beats the Approach's decoys. A latch tuned in the air saves a checkpoint over nothing. The world-reach test allows 2.2 m of climb, but she climbs about 2.6 m. |
| Story, level design | The Ward's exit leads to a place the story does not name. Level Two has no "why", no Ward or Keep on its skyline, and no adversary. Names change from one screen to the next. |
| Art | Cold moonlight and a teal fill light make the Ward blue-gray, where the Keep is warm. The ghosts use four looks that read as an editor overlay. Streets have no roofs. |

## Requirements

Ranked: tier 1 first. Each row is closed by its evidence.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| **Tier 1: the game stops giving answers** | | | |
| SIX-1 | After the Prologue, the reticle shows no w numbers: only "OFF-SLICE" and an arrow. The exact band shows only while a Prism pulse is active. (Closes 014 JOB-4 for the reticle.) | smoke: in Level One the reticle text holds no digits without a pulse, and holds the band with one | verified: `_update_reticle` shows only "OFF-SLICE" and the arrow after the Prologue; the band shows during a Prism pulse. `demo_smoke.gd` (Level One) checks both |
| SIX-2 | No notice or HUD line says where or gives the answer: no "w=7", no "the middle one", no wick location, no "Land there". The spoke notices name the place, not the solution. | grep test over the notice strings | verified: the spoke notices name the place; no w value, no "middle one", no wick location. `_test_notices_never_say_where` (unit) greps the player-facing lines of `main.gd` for each phrase; fails if one comes back |
| **Tier 1: an adversary a player can read** | | | |
| SIX-3 | The Night Watch notices before it takes her: suspicion rises over `WATCH_NOTICE_TIME` (0.45 s) while its lantern goes amber; she is taken only if still seen at the end. | traversal: seen for less than the notice time and gone, not taken; seen longer, taken | verified: suspicion fills over `WATCH_NOTICE_TIME` (Level One 0.45 s, Level Two 0.4 s, Level Three 0.3 s), faster when she is near (up to 5 times at arm's length) and 3 times faster while she shifts in sight (`WATCH_SHIFT_FLASH`); the lantern warms to amber and a quiet alert sounds at the first glimpse. A latch will not tune while a lantern is on her. `_test_watch_notices`: a glimpse is not a catch, suspicion drains. The near rate keeps the shutter crossing a crossing (`_test_ward_wakes`); the shift flash keeps the Lure bay's open shift a sighting (`_test_lure_bay_shadow`) |
| SIX-4 | A lantern call: a watchman past half suspicion turns every watchman within `WATCH_CALL_RADIUS` to her last-seen point for a few seconds. | traversal: a second watchman turns to the point | verified: `_lantern_call`: past half suspicion, watchmen within 14 m walk toward her last-seen point for 3.5 s, eyes open. `_test_watch_notices` checks the second watchman turns to the point |
| SIX-5 | The HUD marks the watch's band (w 0 to 1.3) on the slice bar after the Prologue. | capture | verified: the slice gauge shows the watch band (w 0 to 1.3) in Levels One and Two, and the band label reads WORLD / WATCHED while she touches it. Capture pending (SIX-15 pass) |
| **Tier 1: puzzles that cannot be skipped** | | | |
| SIX-6 | The Approach decoys do not reach the exit floor by a jump and a shift in the air. | traversal: jump, then shift, from each decoy, falls; fails without the fix | verified: the Unwritten margin (x 34.3, over the decoys' lane, solid to w 7.0). She presses on it while she shifts, so it must hold past a jump's air time (0.78 s) from the top of decoy 1's band. `_test_unwritten_decoy_midair_shift` passes with it and fails without it (both decoys) |
| SIX-7 | The Registry crossing is required: the Displacement latch is on the high step, and the tower door opens only from the tower side after she crosses. | level graph: the latch needs the crossing; traversal | verified: the Displacement latch is on the high step (w 5.6 to 7.0). The Registry's tower door is barred on the tower side; F lifts it from the Registry only; a restart bars it again (`_test_registry_bar`). The room table gates the link on `registry_bar`, granted in the Registry. The bot crosses, tunes on the high step and lifts the bar |
| SIX-8 | The watch sees the puzzles: the Row's window is shorter, and the Registry's low step stands in the watch's slice under a Registry watchman. | traversal: the bot's exposed time rises; the wrong-answer tests hold | verified: the Row watchman's round is z -1 to 4 (his back about 4.5 s, was 11). The Registry's low step holds only to w 1.2, under a new Well watchman whose east leg looks at it; the jump to the middle step shifts out of his slice in the air. `_test_well_watch`: taken in his sight, not behind his back. The bot waits for both backs; 56 s, 38 decisions (L1-3 still open) |
| **Tier 1: one fair respawn** | | | |
| SIX-9 | Falls and catches use one respawn: the last safe floor she stood on at the latch, w at least `ALIS_W_FLOOR`, grace, and an overlap check. A latch cannot be tuned in the air. Once she is through the shutter, the gate is a checkpoint. | traversal: tune in air is refused; a fall after the Familiar latch does not land in the watch's slice | verified: `_ward_respawn` serves a fall and a catch: w at least `ALIS_W_FLOOR` (now 1.7, off the float edge), the lowest clear slice at the checkpoint (TRV-6), and grace. No tuning in the air; the Familiar latch returns her to the Row side of the racks; standing in the tower with the Ward awake sets a checkpoint. `_test_watch_notices` |
| SIX-10 | `tests/world_reach.gd` uses the real reach: the 60 Hz apex plus the floor's edge slack, and the longer reach of a drop. | world-reach test still passes, or a leak it finds is fixed | verified: `max_rise` is the 60 Hz apex plus 0.3 m of edge slack (2.66 m, was 2.20); drops use their longer reach. `_test_world_slice_is_shut` still passes: no leak at the real reach. The same review found the far bell in reach from the belfry landing's edge: it is 0.3 m higher and the baffle 0.6 m higher; `_test_belfry_wrong_answers` now jumps from the edge too (failed before the fix) |
| **Tier 2: the places and the story join** | | | |
| SIX-11 | One spine from chapter to chapter: the Ward's gate opens on a sea wall and a causeway of dead beacons; Level Two starts on it with the Ward and the Keep behind her; the Outer Beacon's light turns down onto the stair below the tide; Level Three goes down that stair. Every win text, briefing and beat agrees. | text review; a grep test that no "beneath the Ward" route is left | verified: every win text, briefing and beat tells one route (the sea gate, the Ward, its sea wall and causeway, the beacon's light down to the stair, the Index); `l2_beacon` fires at the wick and `l2_kite` at the first kite; the unit test bans "beneath/below the Ward". From the pier Level Two looks back west at the Ward's sea wall, roofs and Chord Tower (its belfry lit in the watch's teal) and the Keep's Bell beyond (`_build_saltbreak_skyline`; capture `saltbreak_look_back`) |
| SIX-12 | Level One says the stakes: the Curator struck the Ward's rolls; the latches are the Bell's notes D, F, A; the Heart is the missing note. One name per thing (the Ward's voice, Chapter, the gate pulse). | text review | verified (text): the Registry names the Curator and its order; the belfry names D, F, A and the cracked fourth mould; the first latch makes the Heart hum; one name each for the Ward's voice, Chapter and the gate pulse (the HUD shows the pulse only once it runs) |
| **Tier 2: Level Two has an adversary that flies** | | | |
| SIX-13 | The Wrack Kites: flying lantern kites that search in four dimensions. They plan with A* over a coarse grid in x, y, z and w (`FlightGraph`, from `AStar3D`), toward the most likely place in a shared belief. Each kite has a home band and shifts slower than Alis. A sounding is telegraphed for 1 s before it tests a disc below the kite; roofs hide her. A kite marks her; it does not take her. A mark calls the causeway's watch. | unit: the path prefers xz detours to large w moves; traversal: a shift during the telegraph avoids the mark; cover hides her; the bot plays Level Two whole | verified (ADR 0019): `agents/flight_graph.gd` (A* over x, y, z and w; w costs 3 a unit) and `agents/wrack_kite.gd` (belief, sight in its band, roofs hide her, a sweep in w on patrol, 4.5 m/s, 0.6 w/s). Two kites over the isle and the helix. The maintainer chose mark, then catch: the first hit marks her 10 s and calls the watch; a second takes her to her checkpoint with an unsecured wick. Unit: `_test_flight_graph_4d` (fails with free w moves), `_test_belief_disc_and_peak`. Traversal: `_test_wrack_kites` (telegraph then mark; second hit takes her; a 0.4 s reaction and a real shift dodge it, fails with no telegraph; the shelter hides her). The bot plays Level Two whole with both kites live |
| SIX-14 | Level Two is harder and longer than Level One: the watch on the causeway, two kites, and fewer hints. | bot time and decisions logged; more than Level One's | partial: a beacon keeper walks the deck in the world's slice, and the causeway is chalked in his slice behind his back; a kite's mark calls him. The isle's shelter and the deck's lean-to make cover a verb. Notice 0.4 s. The bot takes 28 s (was 25), not longer than Level One's 56 s: the chapter needs more places that hold her under the kites (a level-design pass), not padding |
| SIX-18 | Each chapter beats the one before on the bot's whole-run time and on required content (the yardstick above): Level One over 63 s, Level Two over Level One, with new required rooms or beats, not waits. | `_report_decision_gaps` times; a test that each chapter's bot time exceeds the last | proposed |
| **Tier 3: the look** | | | |
| SIX-15 | The Ward is lit like the Keep: lower moonlight, no teal fill, warm gas lamps as the main light in the streets. | before/after capture | proposed |
| SIX-16 | One ghost language: a ghost keeps its own color, desaturated, with a teal rim, and fades with w distance; strong color only for a blocker. | before/after capture | proposed |
| SIX-17 | Roofs, eaves and chimneys over the Row; the Registry's dome; puzzle pieces that look like things (bells, lecterns). | capture | proposed |

## Triage notes

- **Not a finding:** "THE BELL'S THROAT notice fires in Level One" (challenge).
  The Level One hint branch returns before that Prologue code; checked.
- **Kept:** the client's "Stay out of it and they walk past you" (the
  challenge lens wanted it cut). The Row, the Registry and the shutter now
  make her step into the watch's slice, so the line sets up the rule the
  chapter then breaks (the story lens's reading).
- **Kept for the playtest:** `WATCH_RANGE` stays 9 m and `WATCH_GRACE`
  2.5 s; the notice time, the call and the new exposures change the feel
  first. The ward sweep's 71% open time stays: the Approach's challenge is
  now the margin and the Spool.
- **The yardstick (maintainer, 2026-12-07):** "each level longer than the
  last" is measured by both the bot's whole-run time and the required content
  (ideas per puzzle, wrong answers that look right, threats). Each chapter
  beats the one before on both, with new required rooms or beats, not waits.
  By that measure Level One (56 s against 63 s) and Level Two (28 s) still
  owe length (SIX-18).
- **Deferred to the look pass (SIX-15 to SIX-17):** the plague-doctor read of
  the watch's hats, a warm lantern with a teal lens, footsteps and a drawn
  cone, the Keep's skyline silhouette, the archive's mosaic floor.

## Order of work

Small steps, each ending with `make test` green.

1. SIX-1, SIX-2: the answers come off the screen.
2. SIX-3 to SIX-5: the watch can be read.
3. SIX-6, SIX-9, SIX-10: physics holes and one respawn.
4. SIX-7, SIX-8: harder spokes; measure the bot again.
5. SIX-11, SIX-12: the story spine.
6. SIX-13, SIX-14: Level Two and the Wrack Kites.
7. SIX-15 to SIX-17: the look.
