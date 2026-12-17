# Handoff

Where the project stands, what is next, and what needs a human. This file
holds the current state only: the history lives in `git log`, the
[ADRs](docs/adr/README.md) and the devlog (`docs/devlog/`).

**Status (2026-12-14).** The Prologue and three chapters are playable end to
end, and bots play all four. The TRV-10 camera-clearance fixes and the shared
coast are on `main` (#166, #167). A muted Level Three whole-route run passed:
53 decisions in 98 seconds; PLC-1 found zero of 182 standing points open to
the sky, and TRV-10 found zero unclassified camera contacts.

The Level Three interior is complete; its physical connection from the
Saltbreak sea entrance to the crypt under the Keep is not. That is step 0 of
the goal run (spec 022, CHP-0). The player's shell is in:
save and continue at every checkpoint (ADRs 0021, 0022), pause, settings, a
chapter select that keeps the save (ADR 0035), and credits after the last
chapter that say how the game is made (SHIP-6). Release builds for Linux and
Windows boot every chapter in CI and go to a GitHub release on a version tag
(ADR 0023); the first tag, `v0.5.0`, is the maintainer's call. The frame
budget is measured honestly now (ADR 0028): it holds when the laptop is cool
and is over by up to 1.5 ms in two views when it is warm. The arc is decided
(ADR 0024) and not built. **The weak points:** no human playtests yet and the
Chart Hall's light budget (ADR 0029). Open decisions are proposed ADRs 0029,
0030, 0032, 0033, 0047, 0048, and 0049; ADR 0031 is built but still awaits
the maintainer's difficulty decision. See "Decisions needed".

## Goal run (2026-12-14): the rest of the chapters

> Build the arc of spec 015 (ADR 0024) on `main`: chapters 4 to 6 and the
> finale, from the title to the credits, with the bots finishing the whole
> campaign. Keep the architecture review's rules as gates for each new
> chapter from its first PR.

The goal is [spec 022](specs/022-the-rest-of-the-chapters.md) (SHIP-11).
Each step is one branch from `origin/main` and one squash-merged PR; `main`
stays green and playable after each merge (CHP-14). New chapters are
builders in `levels/`, and `main.gd` does not grow (CHP-15). The order:
CHP-0 the Index's site connection, CHP-1 the Chart lights, CHP-2 the
strongroom's two cells, CHP-3 the first interlude, then the tools and
chapters 4 to 6 by act, then the full lock, the blitz, the minds and the
endings. Feel questions go to "Playtest questions"; they do not stop the run.

Progress: spec written (2026-12-14, #168). CHP-0a, the Index's site anchors (ADR 0046): the Heart under the Keep, the West Seal under the causeway, the floor at site -34. CHP-0b, the stair beneath the tide: Level Three opens on it (119 s for the bot, was 98). CHP-1, the Chart lights: each act's plate lights when the act is won and stays lit in the save (`hub_chart_plates`). CHP-2, the strongroom's first cells: played and solved by the maintainer, then joined to the campaign as an interlude after the Index, entered down a stair and through the crown's hatch (ADRs 0052, 0053; `strongroom.tscn`). Next: CHP-3, the first interlude; its first job is a cheaper way to add a stage to `main.gd` (ADR 0052). Found on the way: TRV-10 samples the camera every 4th frame, and two real clips in Level Two fall between its samples (the undertide gangway's lantern frame at Saltbreak x 27.8 on 'undertide: walk one'; the Fourfold Helix's bridge frame 07 on the jump onto span 4). A shift in the frame count's phase showed them; fix them and sample every frame (CHP-13).

## Milestone M6 (atmosphere and proof): waits for outside players

> Three uncoached players finish the **desktop** Prologue in 8-15 minutes and
> none of them calls it cartoony in their written notes (`specs/playtests/`, to
> be created).
> Every hub viewpoint passes the strict image stats plus new stone-repetition
> and stone-value checks. Native p95 is at or under 16.7 ms.

## Next, in priority order

**Architecture review (2026-12-11).** A review agent judged the keep as a
building (61 captures, support and roof probes). The roof rule holds. The
maintainer decided its four questions in ADRs 0043 to 0046: one real site
plan (the Keep on a rock; the Ward on its lower terrace; the causeway to an
islet), sea-fortress walls (a visual skin and deep reveals; no collision
change), slice platforms with supports in their band (a few named
exceptions), and the Index as a crypt under the rock. Confirmed defects, in
build order:
1. **The Keep has no rock:** its foundations and the wing's walls now go
   below the tide and carry the walls (built 2026-12-12, ADR 0044); the rock
   itself is built in the Prologue (2026-12-12, ADR 0043: three ragged
   tiers to y -10; feel question: the tiers read a little like terraces,
   and a sculpted cliff mesh may be wanted). The Ward sea datum is now
   shared with the Prologue vista; Keep-local sea and foundation bottoms are
   -33.5 and -34.5 m (2026-12-13, ADRs 0043-0044). The
   Ward's sea wall and lamp-walk post, Saltbreak's low outer stairs, Loft
   yard, second sluice pillar and far arch piers now stand on footings
   (built 2026-12-12).
2. **The chapters copy the Prologue's sea:** `_build_keep_exterior` runs in
   Levels One and Two at the same positions. The undercroft arcade is now
   the Prologue's only (2026-12-12). Initial Prologue/Ward/Saltbreak reference
   transforms now place the shared coast vista and true-scale Keep, and the
   Prologue's water and coastal vista are lowered 20 m locally. The full site
   table is not settled: its X/Z origin now uses the lower landing of the
   Ward-exit/Saltbreak-arrival seam, and the accepted Keep bearing is measured
   from that point. A 15-step stair descends 3.0 m over 5.5 m from the
   Lamp-walk post deck to the lower landing; that deck aligns with the
   Saltbreak departure pier. Farshore island/tide-tower coordinates remain
   Prologue-local.
   See ADRs 0043 and 0046 for source measurements and open questions. The far
   Keep is now the real Keep at true scale (`KeepModel`, built 2026-12-12).
   Look question: its rock is one plain block (a battered cliff may be
   wanted), and from the water stair the front rooms hide the Bell Tower's rose.
3. **Thin walls and toy stairs:** walls 0.4 to 0.6 m; stair risers 0.42 m
   (hub) and 0.7 m (Saltbreak); visual treads at about 0.2 m, collision
   unchanged. The hub's stairs are built (`HubBuilder.VISUAL_RISE` 0.2;
   `shots/contact_73_stair_treads.jpg`). The Index's ribs land on
   pilasters and plinths (ADR 0044, `shots/contact_76_index_pilasters.jpg`).
   The Prologue's outer walls have their 1.6 m skin, with reveals and
   lintels at the doors (ADR 0044, `shots/contact_77_outer_wall_skin.jpg`).
   The Ward has the skin too (`shots/contact_79_ward_wall_skin.jpg`).
   Still open: Saltbreak's outer stairs (a decision: ADR 0047), and the
   skin on Saltbreak and the Index exterior.
   - Look question: the skin barely shows at a distance. Should it carry a
     plinth course or a string course so the extra depth reads?
4. **Purpose and connection:** the Saltbreak frames (a decision: ADR
   0048). The sea gate's ward holds an iron portcullis that the Heart draws
   up (PLC-12, `shots/contact_85_sea_gate_portcullis.jpg`). The tide engine stands on segmental
   arches with a walking beam over its channel (PLC-11,
   `shots/contact_84_tide_engine_arches.jpg`). The Index's halls
   now differ in section: a tall choir, the locks under transverse arches
   (PLC-10, `shots/contact_83_index_sections.jpg`); the width stays the
   level's. Built: the aqueducts that reach the Keep go into it at
   an inlet, not at blank stone, and the roofed walks end at a door (spec
   019 PLC-8, `shots/contact_80_aqueduct_inlets.jpg`,
   `shots/contact_82_walkway_doors.jpg`; look question: the Bellward
   walk's door stays dark under its lamp, likely the renderer's light limit
   per object on the long walk mesh); the Ward's halls, the
   Registry's long face among them, have buttresses and lancets (PLC-9,
   `shots/contact_81_ward_facades.jpg`).
5. **The Index's site connection is built** (spec 022 CHP-0, ADR 0046,
   2026-12-14). The nave has a site transform: the Heart under the Keep, the
   West Seal under the causeway's first span, the floor at site -34. Level
   Three opens on the stair beneath the tide (`levels/index_descent.gd`):
   from Level Two's exit (the same site point and floor) through the reading
   hall's south wall, down a flight to the Tide Chamber 1 m over the sea
   (the surge, solid in the Sea Slice; a lancet on the Keep), under the tide
   to the Drowned Landing (a floor only low in the Sea Slice, over a shaft),
   and under the causeway to the West Seal, which has a door now. The
   chambers are octagons: squared to the nave, their diagonal faces lie on
   the sea entrance's axes. The Index's clocks and wardens wake at the
   threshold, so the Index meets her as it did. Not done: the islet terrain
   at the sea door (Level Two), and the causeway and sea entrance are not
   drawn in Level Three (only the Keep, the sea and the vista; no view on
   the stair shows them).

**Review findings (2026-12-11).** A review agent ran the maintainer's brief
(captures, one probe, the code; no live input). The maintainer decided its
four questions in ADRs 0039 to 0042. Build order:
1. **Index spawn and catch** ([ADR 0039](docs/adr/0039-an-index-sighting-returns-to-a-latch.md)):
   built (spec 018 FUL-7). The West warden's post is 4 m from the threshold,
   in a band above her starting slice; a sighting returns her to her last
   checkpoint with what she carries, and the tools refill. A chapter now
   opens with two lines on screen and its brief in the field log (spec 004
   HUD-7), and the directive folds to the lens title and the w gauge after
   10 s; a new directive or H opens it again (HUD-8). Item 1 is built.
2. **Ghost colors** ([ADR 0040](docs/adr/0040-ghosts-are-one-teal-family.md)):
   built (spec 020 SHIP-8b, `shots/contact_59_teal_ghosts.jpg`). Every ghost
   is tidal glass with a 15% hint of its material.
3. **Wear per place (item 8b).** The review's two stone findings are built
   (spec 011 ATM-11f): the white joint lines were moon glints on unlit faces
   (the shader now knows the moon), and the Keep's stone weathers dark above
   its roof walk (merlons 136 to 92), under the open sky only: the tall
   rooms' insides are kept out of it (ATM-11k; the Bell Tower's lit walls
   had gone dark). `lost` is set per place (ATM-11g).
   The Keep's and the Ward's stone is damp to a tide line above their sea
   (ATM-11h; not visible from the vistas, so a close view is still needed).
   Soot rises above every flame (ATM-11i; in game -10% above an annex
   sconce, `hub_annex_sconce`). Look question: the soot is restrained;
   stronger if it reads too clean. The floor is worn smooth through the
   hub's and the Ward's doorways (ATM-11j). Item 3 is built.
4. **The floor third** ([ADR 0041](docs/adr/0041-the-floor-is-third.md)):
   built (`shots/contact_62_floor_third.jpg`). **Clues as diagrams**
   ([ADR 0042](docs/adr/0042-clues-are-diagrams.md)): the Turning
   Gallery's plate is engraved, and its values go to the field log
   (`shots/contact_66_gallery_plate.jpg`); the Fold cradle too, both drawn
   from the cradles' numbers (`shots/contact_67_plates_from_data.jpg`).
   Playtest question: can players solve K then Z (and Z Z Z) with the field
   log closed? Look question: the Fold plate is dim in its corner; a small
   lamp may be wanted.
5. Later: worn oxblood enamel (it reads quilted and pink), the tide engine and
   sea gate, the hands' pose (item 4).

**The road to a game you can ship** ([spec 020](specs/020-a-game-you-can-ship.md),
2026-12-09): the art round is done (PLC-6, the shots in CI, is deferred: too slow); the
player's shell (save and continue, pause, settings); the first release
(`v0.5.0`, Linux and Windows builds; no outside players are lined up, so
playtests wait until the arc is built); performance on the release build;
then the arc (spec 015, decided: the lock's prototype first).

Each step goes through the spec loop (spec row, change, evidence, record) on
its own branch and squash-merged PR.

**Now: spec 019, each level a place in the keep (2026-12-08).** The art
passes go level by level ([spec 019](specs/019-each-level-a-place.md),
[ADR 0020](docs/adr/0020-levels-are-enclosed-buildings.md)). The rule: where
she can stand there is a solid roof, unless the level declares open air
(`OPEN_AIR`, tested in every whole-chapter run); each level has its own
character in the keep's one masonry; gates are oxblood enamel set in brass.
Done: the Prologue's Keep (`levels/keep_buildings.gd`: the bell loft raised
into the Bell Tower with a louvred stage and a slate spire, the gallery's lead
roof and a glazed lantern under the clerestory hatch, roofs on the low rooms,
the wards in brass, sconces in the hall). Done: the north wing (the Parallax
Annex as a roofed hall; the Orrery chamber as an observatory under a verdigris
dome). The only open air in the Prologue is the roof walk and the Orrery
crossing.
Done: Level One (`levels/ward_buildings.gd`: the Registry under a timber
roof, the belfry raised to a louvred bell stage, the Chord Tower lidded and
closed to the east by a door onto the ink span, the strip's arches set into
the buildings, the Ward's gates in brass, lanterns at the lamp-walk gate).
Done: Level Two (the Index's sea entrance as one roofed building in the sea,
the beacon gallery raised to a lantern tower, a well-house over the cistern,
footings under everything that stood on the air; `levels/saltbreak_buildings.gd`
and the `SEA_ENTRANCE` plan in `levels/index_nave.gd`). Done: Level Three's
interior. The Drowned Index is one vaulted nave of six halls
(`levels/index_nave.gd`, meshes from `levels/vaults.gd`): the Stacks, the
Turning Gallery (wheels, the chasm's tidewater), the Sounding Choir (organ
pipes), the Drift Locks (iron lock frames, valves), the Fold Cradle (a turning
armillary) and the Heart (the Fourfold Rose, candle stands, the reliquary
under a pinnacle). The physical connection from the sea entrance to this
crypt is still open; see the site-connection item under "Next, in priority
order". Done: the Keep from
the sea (PLC-7, `levels/keep_vista.gd`): stone lighthouses, walled islands,
aqueducts and covered walkways to the Keep. The shots in CI (PLC-6) are deferred: too
slow in software. Done: SHIP-1a, save and
continue by chapter (`save_game.gd`, ADR 0021). Done: SHIP-2, the pause
menu (`pause_menu.gd`; Esc no longer quits the game; menus share `ui_style.gd`).
Done: SHIP-3, settings
(`game_settings.gd`, `settings_panel.gd`; brightness now persists). SHIP-1b and SHIP-1c: every chapter saves each checkpoint as a snapshot (ADR
0022). Risk: a flag added to `PROGRESS_TRANSIENT` by mistake, with no
visible effect, is not found by the fingerprint test. Playtest question: a
Ward load at the Lamp-walk puts her in the watchman's slice with his round
restarted (the bot finishes from there; is it fair to a player?). Done:
SHIP-7, the release builds (ADR 0023): `export_presets.cfg` (Linux and
Windows, one file each), `make release-check` (export, then boot the build
into the title and each chapter), and `release.yml` (a `v*` tag exports,
boots Linux and Windows, and attaches the zips to a GitHub release). The
first boot check found that the export left out `agents/`; no chapter loaded.
Fixed with it: `make test` boots chapter scenes as real play, and since
SHIP-1a each boot wrote the player's own `save.json` (and could restore from
it). The boots now use `build/test-userdata`.
Decision needed: push the tag `v0.5.0` when you want the first release
(`git tag v0.5.0 && git push origin v0.5.0`). Next: SHIP-10, performance
on the release build. SHIP-10 is partial: `make profile` now measures
every chapter honestly (X11, Mesa `vblank_mode=0`; under Wayland the old
numbers were the desktop's vsync). Cool, all 16 views pass; warm, the Chart
Hall (18.2 ms p95) and the beacon tower (17.6) are over. The findings and the
next fixes are in spec 020, "SHIP-10 findings". Done: the kites' belief at
20 Hz (beacon tower p95 -1.4 ms). Decision needed: the
Chart Hall's light budget (fewer candle lights, or no moon shadow indoors).
The Python dev tools need 3.12 or newer (maintainer, 2026-12-10: the floors
now follow the newest releases; `uv python install 3.12` on a 22.04 machine).
`make shots --strict`
passes for the whole game; run it before each look PR.
Playtest: does the Index read as one building, and each hall as its own room?
Does the sea entrance read as the Index's door from the outer stair? Is the
beacon tower's closed east wall fair (no hint said to go over it)? Does the
Ward read as a quarter of buildings round open streets, and is the belfry
bright enough under its roof? Does the Bell Tower read as the Keep's landmark
from the roof walk and the sea, and is the hall still warm enough without the
moonlit oculus? Is the Orrery's starry ceiling too dim, and does the annex
read as a hall or a shaft? From the sea, does the Keep read as one fortress,
and do the aqueducts crowd the Orrery crossing's view of the open sea? Is
CONTINUE's chapter-start enough, or does losing mid-chapter progress hurt?

**Before: spec 017, the six-lens review (2026-12-07).** Six reviewers (art,
level design, story, challenge, physics, gameplay) read Level One through one
lens each; [spec 017](specs/017-six-lens-review.md) ranks what they found.
Done in Level One: the reticle gives no numbers after the Prologue (the Prism
does); no notice says where; the watch notices before it takes her (faster
when near or when she shifts in sight), calls the watchmen near it, and is
marked on the slice gauge; the Approach's decoys cannot be beaten by a
mid-air shift (the margin); the Registry crossing is required (latch on the
high step, the tower door barred from the tower side); a Well watchman and a
shorter Row round put the watch inside the puzzles; one respawn for falls and
catches; the world-reach test uses the real jump. The story is one route
from the Keep to the Index (PR #52). Level Two (branch
`feat/level-two-wrack-kites`, ADR 0019): the Wrack Kites, flying lantern kites
that plan with A* over x, y, z and w toward a belief; the maintainer chose
"mark, then catch". A beacon keeper walks the deck; cover (the isle's
shelter, the deck's lean-to) is the chapter's new verb; the Ward and the Keep
stand on its skyline. Still open: Level Two is harder but not longer (bot
28 s against Level One's 56 s), a level-design pass (SIX-14); then the look
(SIX-15 to SIX-17).
Spec 018 (full-length chapters, branch `feat/full-length-chapters`): each
chapter gets a third act after its tool's safe room. Level One's is the
Lamp-walk: the Ward's sea wall, a gate open only in the watch's slice, and two
unwritten brackets over a breach (the Spool shows the swinging one). Bot: Level
One 73 s (was 56) over the Prologue's 63 s. Level Two's act (FUL-3): the
Tide Stair, the Wreckers' Loft (the lens, under two kites), then into the
Index: the surge (a climb through w ahead of the rising water, a tether pin,
and three chain rungs to a chain pin; rung two is in low slices, so she cannot
stop there), the flooded stacks (chalk a shelf in drowned slices; carry a stick in)
and the reading room (bookcases each in their own slice, the archivist in
all). Bot: Level Two 92 s (was 28). Drills (FUL-6): Spool, Anchor, Chalk.
Level Three's act (FUL-4): the archive key opens the east door; the
Turning Gallery (a 4D cradle sets a bridge: K then Z; chalk it past the
warden), the Sounding Choir (one lure sinks through two wardens' slices in
turn), the Drift Locks (four windows drifting through w), the Fold Cradle (Z
three times: one turn back), and the heart (the Unwritten Way; the
reliquary's window; mark, take the catalogue, recall ahead of the water). Bot:
Level Three 98 s (was 26). All six tools have first-use drills. Prologue 63,
Level One 73, Level Two 92, Level Three 98 (FUL-1 checks all four).
Playtest: the Lamp-walk gate's wait, and whether players find bracket two
without the Spool hint. Playtest: the surge's rate (0.4 w a second); do
players see they must carry a chalk stick into the Index, and is the
return-to-the-door fair when they did not? Can players read which bookcase
is in which slice? Level Three: is K-then-Z (gallery) and Z-three-times
(fold) readable from the plates alone? Is the choir's lure timing (shift
between screens 4 to 6 s after the throw) fair on a first try? Do players
think to mark before lifting the catalogue (the client's line is the only
hint)? Playtest: the kites' one-second warning, the 10 s mark, and two kites. Fair?
Do players find the shelters without a hint?
Playtest: the watch's notice time (0.45 s at the lantern's reach, a fifth of
that at arm's length, three times faster while she shifts in sight). Too
quick to read, or too slow to fear?
Playtest: the Row watchman's back is turned about 4.5 s, the Well
watchman's about 4.5 s. Too tight with the shift in and out?

**Before: spec 016, the Level One pass (2026-12-05).** The maintainer found
Level One a letdown after the Prologue: a straight hall, no enemy, little
story. [Spec 016](specs/016-level-one-pass.md) re-lays it as a district.
Done: step 1, the shell (L1-1, L1-2): `levels/ward_hub.gd` is built by
`HubBuilder.build_shell()`, which the Prologue now shares. Step 2, the Night
Watch (L1-4, L1-5; also 014's WS-6 for Level One): three watchmen in the
world's slice; the Familiar latch can be tuned only there. The bot takes
40 s (was 12 s). Step 3 in part (L1-6): the Row's racks (walk in where the
watch sees) and the Registry's rolls screen (the high step is now needed).
Still to do in L1-6: the belfry's puzzle and the Echo Spool in a spoke.
Step 4 (L1-7, L1-8): the Keep across the water from the water stair, room
beats, and her name on a door behind the racks. Step 5 in part (L1-9): relief,
arches, fountain, house fronts, the tower's belfry, the Registry's shelves
(`shots/contact_41_ward_look.jpg`). L1-6 done: the belfry is two bells that swing through one slice and ring in
turn; she holds that slice (perch above, baffle below) and crosses in rhythm.
A side review found the first version (a shear ride and a mid-air shift)
repeated the Approach; the maintainer chose the swinging bells
(`shots/contact_42_ward_belfry.jpg`). The water stair is lit and dressed.
Still open: the district is less warm than the strip was, and the chapter is 42 s
by the bot (51 s now), not longer than the Prologue's 63 s (L1-3).
L1-10 (the maintainer chose the fourth beat): when the chord rings, the
Ward wakes. Chord shutters fill both doors into the Chord Tower in every slice
but the watch's, and the watch gathers at them, so the way to the gate is a
crossing in the world's slice behind two watchmen's backs. The bot now takes
56 s (the Prologue: 63 s, with its Orrery). Still open: is the bot's time the
right measure, or ideas per puzzle and wrong answers?
Playtest: being seen at the shutter returns her to her last latch, which may
be the far side of the belfry. Too costly?
L1-11: the Night Watch, the Index wardens and the Lamplighter have real
bodies now (`levels/figures.gd`, `shots/contact_45_adversaries.jpg`). They
still glide: a walk cycle is a look item.
Note: `tools/capture.gd` prints "4 resources still in use at exit" on every
run; it was there before this pass.
Playtest: the belfry's bells hold her slice 3 s a swing and overlap about
0.5 s at each end. Too tight, or too easy? Tune `BELFRY_SWING` (smaller is
longer windows) and the far bell's phase.
- **Playtest question:** is being returned to the last latch (latches kept)
  the right cost for being seen, or too soft for a chapter after the
  Lamplighter? Level Three restarts the chapter.
- **Known: the look went back.** The rooms are bare brick; the strip's glass,
  vaults and brass did not fit rooms (`shots/contact_39_ward_district.jpg`).
  The arch crowns float over the square without their arches. L1-9 fixes it.
- `TRAVERSAL_ONLY=<name>` runs one traversal test, for fast level work.

**Then: spec 014, the review pass (2026-12-05).** Four reviewers (art
director, level designer, first-time player, narrative designer) played the
game; their findings, ranked, are the rows of
[spec 014](specs/014-review-pass.md), and the long-run arc they drafted is
[spec 015](specs/015-the-arc.md) (proposed). The maintainer asked to address
all of them, in order:
1. **The world's slice** (WS-1 to WS-6): `W_WORLD = 0.5` is where the world
   lives; a flood test (`tests/world_reach.gd`) proves no non-shifting thief
   passes a barrier. Done: WS-1 to WS-4 (the hub's calibration is now
   mandatory: a full-height partition and the glaziers' pit). Next: WS-5
   (Fold Chalk the only way past the portcullis), WS-6 (the Lamplighter in
   the world's slice; a guard each in Levels One and Two).
2. **The job dossier and an honest HUD** (JOB-1 to JOB-4).
3. **The look** (ART-1 to ART-5): stained glass, pointed arches, roofs, hero
   props, grit.
4. **Flow and story** (FLOW-1 to FLOW-3).

**M6 progress:** spec 011 measures the look against the mood board.
Merged so far:
- slate stone with proud blocks and a light grade (#7);
- the stone shader, which varies every block in every copy of the tile
  ([ADR 0011](docs/adr/0011-stone-shader-per-block-variation.md)). On the
  probes, the worst pair of neighboring tiles' block surfaces is 0.71 (it was 1.00).
- flagstone floors and a stone look per level: the Keep, the Ward, the
  Saltbreak and the Drowned Index
  ([ADR 0012](docs/adr/0012-level-stone-kits.md)).
- ornate chandeliers and candelabra built from a lathe and a sweep
  ([ADR 0013](docs/adr/0013-procedural-ornate-fittings.md)).
- gloved first-person hands in a coat sleeve, with the Seamfinder on the left
  wrist and a leather PBR set
  ([ADR 0014](docs/adr/0014-procedural-gloved-hands.md)).
- the renderer spike: Compatibility is kept
  ([ADR 0016](docs/adr/0016-renderer-spike-keep-compatibility.md)). Forward+
  misses the 16.7 ms p95 budget on the reference iGPU (13-24 ms bare, 20-33 ms
  with SSAO, SSIL and volumetric fog). The spike also found slate slice blocks
  glowing as if they were slice feedback; with only phase and vault colors
  glowing now (REN-6), both renderers draw the same frame.
- wall relief in dressed limestone on every built hub wall (ATM-13, partial).
  No bare run is over 6 m, it works round existing dressing, and rooms side by
  side now share one wall (a doorway test guards every door).

ATM-1, 3 and 4 are partial: they need key lights and roofs, not grading.

The maintainer's direction (2026-12-03): keep doing art passes until the game
matches the mood board and its feel, detail first, desktop only. After the
relief PR, though, the story and level-design pass comes first (spec 012).

0. **Story and level pass** (specs 012 and 013): built; waiting on the
   maintainer's playthrough. Done:
    - **Story** (STO-1..4): the radio follows the hub; the opening says why it
      is Alis; the entrance is shown (the client's line, the skiff, the barred
      stair door). The protagonist is Alis Coxwell
      ([ADR 0017](docs/adr/0017-protagonist-alis-coxwell.md)).
    - **Tightening** (LD-9): the bot plays the hub in 63 s, never more than
      7.0 s without a decision, and a gate keeps it under 12 s.
    - **Harder puzzles** (LD-10): every Prologue spoke ends in a two-idea room
      with a wrong answer that looks right: the treasury curtain, the Bell's
      corbel, span two on the tide.
    - **Each chapter harder** (LD-11): whole-chapter bot runs for Levels One
      to Three, and a per-chapter table in spec 012. Level Three's maze gaps
      open only in their warden's slice.
    - **Routes proven** (LD-7, LD-8): every chapter spawn to exit by real
      keys, w sweeps in every chapter's puzzle rooms, the first shift inside
      60 s, the controls on demand.
    - **Maps earned** (LD-12): after the Prologue each chapter's chart station
      is hidden; the field chart is a surveyor's chart in a brass case.
    - **The gadgets** (spec 013, GAD-1..7): one tool earned per chapter, each
      with a safe room and a puzzle whose wrong use fails safely. The Prologue
      gives the Prism; Level One the Echo Spool (the Unwritten Approach);
      Level Two the Phase Anchor and its recall (the Sluice Cistern, the tide
      sluice) and Fold Chalk (the beacon gallery and stair); Level Three the
      Hypersphere Lure (the Lure bay) and the Rotor Gauntlet (the cradle that
      holds the archive key). The wrist lens shows chalk and Lures left; a
      reset refills them. Chalk against an Index warden's sight is allowed: it
      can only hide her by closing her own way.
    - **The hands move** (ATM-14): shoulders, breathing, a walking swing, look
      lag, jumps, the lens raised while shifting, a gesture per tool.

   Still open in level design: LD-3 (landmarks measured with rays), LD-4
   (each room's props say its purpose), LD-6 (teaching in space, judged in
   playtests), and GAD-2's last step (each tool combined with an earlier one
   in a later chapter, which needs chapters after Level Three).

    Playtest questions, batched for the maintainer's playthrough at the end:
    - **the strongroom trial (CHP-2, spec 022's pause point): is the lock
      fun?** "The arc bends if it is not." Design R1 (ADR 0052): the ward
      pin on her own cell, the bead pin set by the Lure's section, the
      vault turned under her feet; 7 turns, 1 chalk, 1 throw at minimum. The
      estimate is 8 to 15 minutes for a first solve. Can the turns be worked
      out from the plate and the wall bands, or is it trial and error? Is
      seeing her own cell behind the door the moment of 4D strangeness it
      should be? Is the bead gauge readable? Too hard, too easy? Open
      choices: stand still or ride the cell (stands still now); one stick
      or two; an animated turn; the note pillars and a K wheel in the door
      room. (The look is a first pass: flat inlays, plain cells.)
      After the maintainer's first try (2026-12-15, "can't figure out what
      to do at all"): the plate's Z and K rings, muted cells, the live bead
      gauge and its 3-4-5 plaque, a state line. Is it now hard for the
      right reasons? The reveal: is the Bell's tongue, swelling through w
      over the coffer, the payoff the lock needs? Is the tongue (and
      Marenne's tag) the right story move (spec 015, proposed)? The
      architecture (each room a brass-edged cube of the lock, cogs that
      turn with it): does it read as a place under the Keep?
      After the second try: the tesseract figure by the wheel, the brake
      (F), the ghost bead and pin, the ward bolt, frames in the cell's
      color. Does the figure make the turns click (her teal light in the
      middle cube, the door's room as the teal arm)? Is the ghost enough
      of a hint, or too much? Third playtest (2026-12-16): solved, once the
      oxblood floor named the missing pin. Now in the campaign (ADR 0053):
      does the drop through the crown's hatch land as the way in? Do the
      six faces (grates and hatches in the tint of the cell beyond) help
      the turns click, or add noise?
    - the Chart (CHP-1): in a new game every plate is cold glass; does the
      Chart still read as the Keep's map table, and is a lit plate a reward
      you notice on the way back?
    - the stair beneath the tide (CHP-0b): is the surge readable as the
      world's water, and the ghost landing as the world's stone? Is the
      bay at the stair head too dark (`index_stair_head`)? Does the stair
      read as a way in, or as a long walk?
    - the Lure bay's sink timing;
    - whether the rotor plaque can be reasoned out;
    - whether hidden chart stations feel found or chored;
    - the Saltbreak Span and tide walk shift feel;
    - whether the tide sluice's spool cue is readable;
    - whether the hands' motion feels alive or busy;
    - whether a sighting in the Index restarting the whole chapter is too
      harsh, now the gaps force Alis into each warden's slice;
    - whether the Bell's corbel reads as the way to the seal, and whether
      the mid-air shift there is too tight;
    - whether span two's tide is readable (its tag changes with the tide; the
      faint grind) or just feels unfair;
    - whether the Lure bay's sluice pier reads as the place to shift unseen
      (shifting up in the open there still restarts the chapter);
    - whether a warden's searching lantern (amber) reads apart from its
      patrol lantern (cream): the closest of the cue colors, delta E about
      20 for everyone (SHIP-8 color test);
    - and anywhere "hard" became "unfair".
   Risks from LD-10:
    - shift and drift guards now test where Alis will be this frame as well
      as where she is (TRV-6). In every level, a shift made while running at
      a block is refused about 0.12 m sooner. Play a shift-while-running
      stretch (the Saltbreak Span) to check the feel;
    - the warden moves without physics and can walk through the curtain;
    - the Heart's plinth and the far candelabrum float over the undertide in
      the low slices; the curtain's crimson is a first pass.

   **From the maintainer's walkthrough (2026-12-05).** Fixed: the gallery's
   door to the Chart Hall looked bricked up from the gallery side (the loft's
   foundation filled the hall), a rail barred the annex portal, a false floor
   filled the oculus above the Bell climb (the same foundation), and two
   candelabra stood in the way (the window walk's stair, the service
   passage); tests now probe every doorway, the oculus and every candelabrum.
   Fixed: the cartography station is now a walnut-and-brass survey table with
   an inlaid vellum chart and a mounted brass plaque, replacing the teal box
   and floating label.
   Next, in order:
    - the tide engine and sea gate (the maintainer's screenshot): a deeper
      pass to make them gritty and match the mood board ("I love the
      elements but it is simple");
    - a job dossier: one key for the brief (what and why), what is found and
      what is missing, and the tools carried; never where things are;
    - the long-run shape (proposed, to spec): chapters of exploring and
      collecting; the Chart of Four Waters lights one water per chapter and
      opens a final level; a very hard final 4D lock; a blitz out; bosses
      that are outthought, not fought.

1. **Roofs and vaults** (done by spec 019 and ADR 0020: every level is a roofed building, tested; the notes below are older). Wall relief has landed (ATM-13): every
   built hub wall has plinths, a cornice, door frames, pilasters at most
   4.8 m apart and string courses, in dressed limestone. It costs +0.3-0.4 ms,
   close to ATM-6's limit, so further dressing must be cheap. Still to do:
    - rib vaults over the hall and the tide engine;
    - a roof, or a stated reason for its sky, in every room;
    - deep door reveals, not just frames;
    - flagstones outside.

   Judge it under Compatibility (ADR 0016).
2. ~~**The feature mosaic**~~ (done 2026-12-11, ATM-11b,
   `shots/contact_55_mosaic_and_compass.jpg`): hand-laid tesserae twice the
   old size, with joints of uneven width and brass strips set over the
   stones; a 7 m compass rose, laid once with a few lost stones, round the
   Chart Hall's map table. The tiled mosaic has no baked decay: it would
   repeat every 2.5 m (item 8b). For the
   maintainer's eye: the table's plinth leaves the floor round it in shadow,
   so the rose's diagonal points are faint from across the hall.
3. ~~**Sconces, lanterns and soot**~~ (done 2026-12-11, ATM-10b): the wall
   candles (`shots/contact_53_sconces_and_soot.jpg`) have a turned cup and a
   dripping candle, an iron rosette and arm fixed to the wall, and soot above
   each flame; the lanterns (`shots/contact_54_lanterns.jpg`) have a turned
   post, a collar, mullions and a cap. For the maintainer's eye: the new
   candle's flame is smaller than the old glowing sphere, so a wall candle
   reads dimmer up close (the ATM-4 warm figures held).
4. **First-person hands** (S, ATM-12): rebuilt (ADR 0014), and partial; they
   move now (ATM-14). Next,
   an asymmetric pose: the left hand raising the Seamfinder, the right holding
   a tool, through `Hands.arm`. Creases that follow the knuckles and wrist.
   Then the maintainer's eye: if they still read "off", say which part.
5. **Art review against the board.** After each of 1-4, a contact sheet of
   every hub viewpoint beside the board, and the maintainer's verdict. Repeat
   passes until both say it matches.
6. **Calibration jump** (superseded on 2026-12-05 by WS-3, spec 014: the mid-air shift between the stairs is now the mandatory test, so the stairs stay apart). Slice stairs A (`w` 0-2.7) and B
   (3.3-5.7) share no `w` at all (`main.gd` `_build_calibration_gallery`), which
   breaks TRV-4's ≥0.4 overlap. Widen the overlap so the first jump needs no
   shift. Then teach the mid-air shift in a safe beat (a fall under 1 m) before
   the Bell steps, with a bot route proof for each.
7. ~~**Retire the corridor fixture**~~ (M; done 2026-12-12, #150 to #158). The shots are ported (2026-12-12):
   no capture view uses `tests/fixtures/prologue_corridor.tscn` now. The
   hub's gallery is the corridor's gallery at the same coordinates, so most
   views kept their numbers; the glass views frame the hub's south window,
   and vault, bell_throat and orrery_chamber look at the real rooms
   (`shots/contact_86_look1_on_the_hub.jpg`). `shot_stats.py --strict`
   passes; the ATM misses fell from 7 to 4 (candles now passes ATM-1, 3
   and 4). Still missed: gallery_start (the red enamel, as before). The real
   Orrery chamber was darker than the fixture's (p10 3, p90 36; warm 0.4%);
   it now has a chandelier over the orrery with a warm throw to the floor,
   and wall candles on its end walls (2026-12-12,
   `shots/contact_88_orrery_chamber_light.jpg`): warm 1.1% (ATM-4 passes),
   range 48 (ATM-3 wants 50). The throw is strong (energy 14) because it
   hangs 3.5 m above the floor with a 9 m reach. Look question: does the
   pool read as the chandelier's, or as too bright for one fitting? Next: the smoke checks that still load CORRIDOR, then delete
   `prologue_layout`, the corridor branch of `_build_level`, `_add_vault`
   and the unused `_dress_keep` parts.
   - **Triage of the smoke checks (2026-12-12).** Three tests load CORRIDOR:
     the main flow (`tests/demo_smoke.gd` line 64 to 882), `_test_dome_escape`
     and `_test_bell_throat_sequence`. The last two test corridor-only
     geometry ("Bell's eastern shelf", an extraction floor at x 30): delete
     them with the fixture, once a hub traversal route covers the Bell's
     escape. A trial run of the main flow on `main.tscn` fails 26 distinct
     checks (53 lines). Sort each one into one of three kinds:
     - *Superseded by a hub rule:* "every freestanding candelabrum should
       cast warm light" (18 lines). The hub merges candle lights per
       cluster (PRO-7, `_cluster_candlelight`), so a stand owns no light.
       Ported (2026-12-12): a hub check puts every stand in a warm cluster
       light's reach (21 keys; mutation, a 0.3 m reach: all 18 outside).
     - *Corridor-only facts:* the low and high bridges, the Orrery Wing's
       tide stone and slanted spans, the safe phase partition, the extraction
       fold's corridor doorway, the doorless vault's facade, the ghost stair's
       readout at the corridor's coordinates. Keep the parts the hub has
       elsewhere (for example the calibration partition) by moving them to
       hub coordinates. The calibration check now runs in the hub too
       (2026-12-12, `_calibration_setup_valid`): it failed there only on
       the corridor's block name "Vault floor", which the rule does not use.
     - *Check each in the hub (it can be a real gap):* "sit over a
       continuous all-slice gallery floor" was a real gap: two candelabra
       hung over the treasury's pit in every slice but the Heart's (fixed
       2026-12-12: one stand on the landing, clear of LD-7, wall candles behind the Heart (ATM-3 holds, p10 10);
       a hub check rays down under every stand and display at w 0.5 and 2.5;
       `shots/contact_87_vault_stands_on_landing.jpg`). The rest were checked
       in the hub on 2026-12-12, and none is a gap:
       - The sea and the black tide's surface: the hub merges its exterior
         by material (`_merge_static_dressing`), so "Black tide" has no name
         there. Ported: a hub check finds the glossy, normal-mapped tide
         material on a drawn mesh (mutation: no normal map fails it).
       - The H field log: ported (it opens, keeps the earlier notices, and
         H closes it); the corridor's check wanted the corridor's text.
       - Counts tuned to the corridor's content: lit banners (hub 2, want
         4), light shafts (1, want 4) and window pools (1, want 2), museum
         displays (2, want 3), `keep_structural_buttress` (6, want 12; the
         hub's facades build their own). Stained glass passes (20). These
         are look questions, not test failures: does the hub want more
         banners and moonlight shafts?
       - The Bell chamber's recesses, glass and inlays: the corridor's own
         Bell chamber. The hub's Bell Tower is another design.
     - Port in small PRs, one kind at a time, each with the trial's line
       count going down.
     - **Where it stands (2026-12-12, after #155).** Done in the hub: the
       floor under every stand and display (#152, a real fix), the tide and
       the field log (#154), PRO-7's cluster lights and the calibration rule
       (#155). The two Bell tests (`_test_dome_escape`,
       `_test_bell_throat_sequence`) test only the corridor branch's
       geometry; the hub's routes climb the Bell's Throat
       (`tests/traversal_test.gd` "hub: climb the Bell's Throat"), so they go
       when that branch goes. The last steps, in order:
       1. ~~Move the main flow's corridor-only checks~~ (done 2026-12-12):
          the bridges' slice test uses the calibration partition and stair B;
          the Orrery Wing finds its blocks by name (the hub's treasury curtain
          drifts too); the ghost stair's readout aims at stair B (it stands
          at y 2.0 to 2.6 in the hub); the calibration hint is found in the
          field log; the portal has 3 arches (the return fold); the vault
          facade and the Bell chamber's recesses were the corridor's own and
          are gone; checks the hub test already makes are removed here; the
          content counts take the hub's numbers as a floor, and the
          corridor's richer counts stay as targets that the smoke test prints
          each run until met (`TARGET:` lines; the maintainer's choice,
          2026-12-12: "as long as the rendering is good").
       2. ~~Switch the main flow to `main.tscn`~~ (done 2026-12-12): it runs
          clean. Only the two Bell tests load the corridor now.
       3. ~~Delete the fixture and the dead corridor code~~ (done
          2026-12-12): the fixture, its boot check in the Makefile, the two
          Bell tests, `prologue_layout` (its 16 branches keep the hub path,
          the default in every chapter), the corridor tail of `_build_level`,
          `_dress_keep`, `_add_vault`, and the corridor-only hints (the
          doorless vault, the dome revelation). Item 7 is done.
7b. ~~**Text size**~~ (done 2026-12-11): TEXT SIZE in settings (1.0, 1.15,
   1.3); the title's briefing and the settings rows scroll (SHIP-8 verified).
7c. ~~**Remapping**~~ (done 2026-12-11): KEYS in settings (ADR 0036). SHIP-4
   verified: the whole Drowned Index plays on pad events.
8. **Split `main.gd`** (L): the spec and ADR are written
   ([spec 021](specs/021-split-main.md), [ADR 0037](docs/adr/0037-split-main-by-moving-code-not-state.md):
   move code, not state). `progress.gd` and `hud.gd` (SPL-6, SPL-4), the
   prop kit (`levels/props.gd`) and the three chapters (`levels/ward.gd`,
   `levels/saltbreak.gd`, `levels/index.gd`) and the gadgets (`gadgets.gd`,
   SPL-8) and the Prologue (`levels/prologue.gd`, 2026-12-12) are done:
   SPL-5 is verified, and `main.gd` is 6,003 lines (from 10,797). Next: the
   player and input code, to get under 4,000 (SPL-7).
   - **Found on the way:** a stone block in the `hub_warden` capture is lit
     on some runs and dark on others, on `main` too. The cause is the light
     cap: 15 hub surfaces and 5 Index surfaces are reached by more than 16
     lights, and the renderer kept a different 16 at each launch. **Fixed**
     (ADR 0051, accepted): the cap is 48, and the light audit fails
     `make test` on a drop (REN-2 verified).
8c. **The camera passes through drawn surfaces** (M; TRV-10, found
   2026-12-12 after the maintainer jumped up through a roof). The traversal
   copies each scene's visible, opaque meshes into a physics space of its own
   and fails if the camera touches an unclassified one. The first run
   (route, place):
   - **Prologue:** the hatch drop ("through the hatch, down to the ledge":
     the gallery's south wall top juts over the drop, at 3.7, 8.3, -4.8);
     stair B's west end (the gallery's Fourfold chandelier hangs into the
     head space); the two lectern walks in the Orrery chamber (through the
     orrery's brass drum, 4.0, 3.7, 64.6); the Heart plinth ("back into the
     hall", the camera at 0.5 to 0.9 m: check whether this is a fall);
     the small Throat's crown (a KeepBuildings mesh at 26.8, 13.4, 6.1);
     the Salt Orchard island after a respawn on span one (4.7, -1.1, 46.6).
   - **Level One (the Ward):** the belfry landing's edge (WardBuildings, 24.7,
     6.8, -15.5). The full-width string course was replaced with a perimeter
     course over the walls; `TRAVERSAL_ONLY=level_one_whole` now reports zero
     camera clips.
   - **Level Two (the Saltbreak):** the undertide's walk one (three meshes at
     27.9, 0.6) and walk five (an arch inlay and plaque at 50.2, 5.5); the
     helix spans' far edges, spans 1 to 4 (possibly the spans' own pieces in
     other slices: check); out along the sluice gangway; into the beacon's
     gallery; through the lit wall to the tide stair head; the sea door
     (the lamp-walk footings, 64.4, -5.4); the black tide on the way to the
     wick (23.2, -7.2: water, probably meant).
   - **Level Three (the Index):** through the sea door (the entrance's
     chandelier, 104.4, 7.8); to the rotor cradle (48.4, 1.6).
   Follow-up on the Prologue critical path: the hatch-drop ribs now frame the
   lantern opening; only the chandelier crossing stair B was moved into the
   side aisle, leaving its companion centered; the Bell Tower's stage course
   now frames an opening at the Throat's measured center. The muted smoke suite
   passes, and `TRAVERSAL_ONLY=hub_critical_path` reports zero camera clips.
   The complete muted traversal suite also passed, reporting 23 TRV-10
   contacts across all four areas. Subsequent Prologue checks classified and
   cleared two more: the Orrery report was the bot's straight-line path
   through the centerpiece between lecterns, so it now takes the southern
   aisle; the Parallax Annex door arch was raised from 5.6 m to 6.2 m to clear
   the jump from the dais to the tide stone. `TRAVERSAL_ONLY=orrery_wing` and
   the hub critical path now each report zero clips. A later full muted run
   completed all four areas and reported 28 TRV-10 contacts; it also caught
   the Annex door head on the jump to the tide stone. Raising
   `ANNEX_DOOR_HEAD` to 6.6 m has since made `TRAVERSAL_ONLY=orrery_wing`
   report zero clips, and the muted smoke suite passes. The subsequent
   pre-commit `make test` run reported 23 contacts and found that the
   checkpoint-restoration route shifted up before clearing the treasury
   curtain, landing at x=31.24 instead of x=33.4. The jump now waits until
   Alis has crossed the curtain before shifting; `TRAVERSAL_ONLY=hub_` passes
   with checkpoint restoration included, and the pre-commit suite passes.
   Another Level Two contact showed the sea-antechamber chandelier intersecting
   the jump to chain rung three; it was raised from 8.2 m to 9.2 m.
   The subsequent continuity pass raised the Fourfold Helix frames and final
   beacon arch, moved the sluice lanterns clear of the gangway camera path, and
   changed the beacon tower's full-width string courses to perimeter courses
   with an opening at the lit east wall. The treasury wrong-answer route now
   drops beside, rather than through, the Heart plinth. The black tide is
   explicitly classified as a nonblocking water surface, and the rotor's open
   armillary hoops as an intentional reach-through detail. The muted full
   traversal now reports zero unclassified contacts and fails on any new one;
   `make test` passes.
8b. **Decrepit, not ruined** (M, the maintainer's direction of 2026-12-11):
   a decaying gothic keep, held back. Cobwebs in corners, under arches and on
   the chandeliers; chips, cracks, stains and the odd broken or tilted
   fitting; the texture generators varied from place to place, so that each
   part of the keep shows why it is worn there (damp by the sea, soot by the
   lamps, footpaths through doorways). The rule: no decay baked into a tiling
   texture, because it repeats with the tile. Decay comes from per-place
   parameters on shared materials, as `shaders/stone.gdshader` does (an ID
   map, a hash per block and per tile copy, a world-space macro layer).
   [ADR 0038](docs/adr/0038-decay-in-the-shader-not-the-tile.md) records it.
   Done (ATM-11c, `shots/contact_56_mosaic_decay.jpg`): the mosaic has an ID
   map and is drawn by the stone shader, with per-stone tone and tilt and a
   `lost` share of stones gone, never in the same place twice. Cobwebs are
   done in every level (ATM-11d, `shots/contact_57_cobwebs.jpg`,
   `shots/contact_58_cobwebs_every_level.jpg`, `levels/cobwebs.gd`): the
   corners of each level's roofed rooms (`main.roofed_rooms`) and the hub's
   doorways, about 17 webs in the hub and 2 to 5 in each chapter. The web
   texture is 256 px with thick strands: thinner ones vanished in the
   mipmaps. For the maintainer's eye: the webs are faint on purpose; say if
   they should read more. A corner with a pier on its seam hides the lower
   half of its web. Next: doorway webs in the chapters (the Index's `ENDS`
   give its doors); then wear set per place (a
   footpath map through doorways in place of the grime map; damp by the
   sea). Cost for the packaging pass: one more hash per pixel on the mosaic
   floors; the web probes add about 0.3 s to the hub's build (2.0 to 2.4 s).
   The guide [Wear a place](docs/guides/wear-a-place.md) gives the steps.
9. **Uncoached playtests** (S each, repeated after 1-4). Create
   `specs/playtests/` and run three. Then tune the Orrery (TRV-9) and the
   warden (band 0.6, retune 0.45 w/s, hearing 7/11 m are guesses), and add one
   route proof with the warden **on**.
10. ~~**Keep the learning track in step**~~ (done 2026-12-10): lesson 10
    (drift and shear), batched evidence in lesson 09, golden values shared by
    Catch2 and `tests/unit_test.gd` (`tests/golden/motion.txt`), and `-Werror`
    in CI.

## Incident: tests wrote the player's settings (2026-12-11)

Run directly (outside `make test`'s sandbox), the smoke suite opened the title
as the current scene, which loads and saves the player's real files. The
text-size test left `"text_size": "largest"` in the player's settings, and
the remap test wrote `controls.json`. Claude removed `controls.json`, and set
`text_size` back to `normal`. The other settings values are defaults now. If
they were changed before, earlier direct runs could have reset them: check
SETTINGS once. The fix: `PlayerFiles.sandbox()` at the start of every test
and tool script, and a smoke check that the player's three files are
unchanged at the end. Without the sandbox, that check fails.

## Decisions needed

Each open decision is a `proposed` ADR with its options and a
recommendation. Mark one accepted (or pick another option) and it gets built.

- **Adversaries (from the enemy art pass, spec 011 ATM-11e):** should the
  Level Two "Index archivist" dress as an archivist (warden-style) instead of
  the sea watch? Should the Lamplighter get the same wear (its solid and
  ghost materials live in `agents/warden.gd`)? Darker brass for the Index
  helms in strong teal light? Play check: does the wear read close up, and
  the kite's rag tail at stealth distance?

- Decided 2026-12-11, to build: ADRs 0039 (Index latch), 0040 (teal
  ghosts), 0041 (floor third), 0042 (diagram clues).
- Decided 2026-12-11, to build: ADRs 0043 (one site plan), 0044 (sea-fortress
  walls), 0045 (slice-platform supports), 0046 (the Index under the rock).
- [ADR 0031](docs/adr/0031-the-hubs-restart-point.md): **how much a fall
  costs.** Built: a fall keeps what she collected (easier than before in the
  Prologue and the Index). Claude accepted this alone; it is a difficulty
  call. Options: keep it, a fall reloads the checkpoint like `R`
  (recommended: harsher, one line), or the old chapter restart.
- [ADR 0043](docs/adr/0043-one-site-plan.md): the maintainer chose the
  measured south-west Keep bearing and the Ward sea datum (2026-12-13).
  Initial reference transforms are implemented and covered by the Godot
  smoke suite. The canonical origin/causeway-head relationship, Farshore
  placements, and Index/islet/crypt connection remain open; do not describe
  the site frame as complete.
- [ADR 0051](docs/adr/0051-light-cap-48-and-audit-in-ci.md)
  (accepted 2026-12-12): the light cap is 48 (and 128 lights in a scene), and
  the light audit fails `make test` on a drop. ADR 0029 (the Chart Hall's
  budget) stays open: the hall is about 0.7 to 1.0 ms slower now.
- [ADR 0050](docs/adr/0050-decoration-counts-floor-and-targets.md)
  (accepted 2026-12-12): decoration counts are a floor at today's Keep,
  with the corridor's richer counts printed as targets.
- [ADR 0049](docs/adr/0049-slice-platform-supports.md): **floating slice
  platforms** (54 bare slabs in four levels; review finding 9). Recommended:
  chains to the vault or a corbel into a near wall, visual, in the slab's
  own w band, so no route changes. Or also solid piers where the space
  below is dead, or leave the slabs abstract.
- [ADR 0048](docs/adr/0048-saltbreak-frames-sheds-or-ruins.md): **the
  Saltbreak's frames** read as scaffolding. Recommended: a ruined covered
  gallery, torn roof in two bays (visual only: the kites see through it, so
  it must never read as shelter). Or real roofs that are cover (a new
  stealth tool), or fewer frames as ruins.
- [ADR 0047](docs/adr/0047-saltbreak-outer-stair-treads.md): **Saltbreak's
  outer stair** (four 0.7 m drops). Recommended: a ramp under 0.2 m drawn
  treads, as in the hub; the stair then needs no jump to go up. Or treads
  at the risers only (the feet go into them), or leave it.
- [ADR 0029](docs/adr/0029-the-chart-halls-light-budget.md): the Chart
  Hall's light budget (no moon shadow indoors, fewer key lights, or a lower
  default preset on integrated GPUs). A look decision.
- [ADR 0030](docs/adr/0030-release-channels-and-signing.md): itch.io or not,
  macOS signing, Windows signing; and when to push `v0.5.0`.
- [ADR 0032](docs/adr/0032-a-pull-toward-the-orrery-wing.md): a pull toward
  the Orrery Wing before the Heart (sound and light).
- [ADR 0033](docs/adr/0033-orrery-difficulty.md): the Orrery's difficulty
  (needs a playtest).
- [ADR 0024](docs/adr/0024-the-arc-memory-three-endings.md), still open: the
  third ending's shape and the Wreck's place, when chapter 5 is specced.
- Minimum GPU ([ADR 0016](docs/adr/0016-renderer-spike-keep-compatibility.md)):
  if it becomes a discrete GPU, Forward+ already draws a matching frame.

Built and accepted, the maintainer can reverse them: Level Three's wardens
hold their posts until she moves ([ADR 0034](docs/adr/0034-level-three-spawn-is-safe.md));
a fall returns her to the checkpoint with her progress ([ADR 0031](docs/adr/0031-the-hubs-restart-point.md), and `R` restarts from the checkpoint).
Recorded as accepted: the entrance through
the clerestory ([ADR 0025](docs/adr/0025-the-entrance-through-the-clerestory.md))
and the phase baffle's side channel
([ADR 0026](docs/adr/0026-the-phase-baffle-keeps-its-side-channel.md)).

## Stale or at risk

- **Image-stat gate is local, not in CI.** The 2026-12-12 report of ten
  LOOK-3 failures describes the old `main` baseline; spec 019 records that
  those views were fixed and `make shots --strict` now passes for the whole
  game. CI still does not render the shots because capture is too slow. Run
  the strict shot check before a look PR.

- **Frame time is noisy on the reference machine** (spec 007, 2026-12-12):
  the same build's GPU time moves by about 25% between runs (thermal).
  Seven views were over the p95 budget in one run and four in another,
  with no change between them. Compare builds interleaved, with a control
  view. Optimization waits for the end (feel first), but the budget
  verdicts of SHIP-10 need several runs before they are believed.

- **The pre-commit hook in a git worktree** (found by the enemy-pass agent,
  2026-12-11): git's hook environment (GIT_DIR, GIT_INDEX_FILE) leaks into
  CMake's FetchContent checkout of Catch2 during `make docs`; it ran
  `git stash` in the worktree's repository. **Fixed:** both hooks run make
  without git's hook variables (`env -u GIT_DIR ...`).
- **Godot's engine logs** go to the real user folder
  (`app_userdata/.../logs/`) in test and probe runs: PlayerFiles.sandbox
  protects the save, settings and controls, not the engine's log rotation.
  Harmless, but runs can set XDG_DATA_HOME to keep the folder clean.

- **Specs verified on the corridor, not the hub:**
    - PERF-2: corridor numbers. Re-measured with `make profile` (ADR 0028,
      2026-12-10): the gallery is 14.1 ms p95 cool, 16.7 warm.
    - TRV-1: describes the corridor route.
    - LOOK-2..5.
    - REN-3: re-run 2026-12-10: the Prologue has 61 of 64 lights, and 19
      large surfaces pass the 16-per-object cap (ADR 0029).
- **Spec 009:** the "sees" fields in LD-3 are authored, not measured with
  rays.
- **Exterior pieces (from the relief PR's reviews, unchanged on main):**
    - the tide engine's north buttresses stand up to 0.65 m into the Chart
      Hall, from its floor to about 4.7 m, and its corner piers there sink
      0.35 m into the hall's south wall;
    - the loft's west buttresses dip into the top of the gallery;
    - the tide engine has no south merlons where nothing stands beyond it.
    Nothing tests the exterior MultiMeshes; fix with the roofs pass.
- **The Orrery Wing looks optional but is required:** see ADR 0032.
- **HUD:** the directive panel covers about 15-20% of every hub frame.
- **HUD shots at 1920x1080:** the reference laptop's screen cannot fit the
  window, so `make shots` takes them at 1850x1040 (`capture.gd` now says so).
- **Never measured:**
    - a playtest of any kind, so "sellable" is unproven.

## Play and check

- **Play:** `make godot` (desktop only, ADR 0015). You go from the roof,
  through the gallery seal (which wakes the Lamplighter) and the Orrery Wing,
  up the Bell climb and the Bell's Throat to the corbel's seal, to the Folded
  Heart and out through the sea gate; Enter then takes you through Levels One
  to Three. `make level-one`, `level-two` and `level-three` start a chapter
  directly. **H** shows the controls and the brief.
- **Check:** `make ci` runs everything CI runs (the pre-push hook runs it too).
  `make shots`, `make profile` and `make renderer-check` need a window.
  `tools/check_repo_settings.sh` reads back the GitHub settings.
- **Process:**
    - Work on feature branches, through PRs from the templates, with a
      Conventional Commit title (the `pr-title` check).
    - Squash merges only. Every check must pass, and the maintainer reviews;
      the maintainer, or an agent asked to merge, uses `gh pr merge --admin`.
    - Agents never push to `main`.
- **Art and audio:** `make art` regenerates them from `tools/`. The generators
  are the source of truth; commit their output.
