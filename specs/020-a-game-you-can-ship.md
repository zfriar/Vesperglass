# 020 A game you can ship

**Ask (maintainer, 2026-12-09):** "What is the next thing to make this game
production and full-game ready?"

The game is free (MIT) and is never for sale. "Ship" means a stranger can
download a build, play it through over several sittings, set it up for their
hands, and finish a whole story. This spec lists what is missing for that and
gives the order.

## Where the game is (2026-12-09)

- **Content.** The Prologue and three chapters, each with a new 4D tool, and
  bots that play all four end to end (63, 73, 92 and 98 s at bot speed). Spec
  019 (each level a place) is done for Levels One to Three; the Prologue is
  next.
- **The player's shell.** A title screen with BEGIN HEIST and EXIT. There is
  no save: quitting loses all progress. There is no pause menu (Esc frees the
  mouse), no settings (volume, mouse, graphics), no chapter select, no credits.
  Keys are read as key codes, so there is no remapping and no gamepad.
- **Builds.** There are no export presets and no release: the only way to play
  is to open the project in Godot.
- **Proof.** Nobody but the maintainer has played it. PRO-7 (60 fps every
  frame) is partial, and the art passes added detail since the last profile.
- **Code.** `main.gd` is 10,400 lines. New level code goes in `levels/`, but
  most of each level still lives in `main.gd`, which is hard for contributors.

## Requirements

| ID | Requirement | Evidence | Status |
|----|-------------|----------|--------|
| SHIP-1a | Progress is saved by chapter (`user://save.json`): on arrival in a chapter, and the next chapter at a win. The title screen offers CONTINUE when a save exists; it starts that chapter with its tools. A missing, corrupt, other-version or unknown save starts a new game. A new heist over a save asks twice. Tests never write the player's save. | `_test_save_game` (unit); `_test_save_and_continue` (smoke: a real scene change); both mutation-checked; ADR 0021 | verified (2026-12-09) |
| SHIP-1b | The Saltbreak saves her progress at each checkpoint (a snapshot: progress values, stories, relics, moved bands, chalk; ADR 0022), and CONTINUE puts her there with it. A save from another build of the chapter is refused. | `_test_level_two_checkpoints` (each checkpoint of the whole run, through JSON, rebuilds the same chapter fingerprint; from the last, she finishes); `_test_save_and_continue`; `_test_save_game`; mutation-checked | verified (2026-12-09) |
| SHIP-1c | The Prologue, the Ward and the Index save checkpoints the same way: their restore effects (the wing checkpoint, the Ward's waking, the Chord Gate, the sweep, the rotor and cradles, the Seam Echo charge, the tool drills); the tools' marks are saved (ADR 0022, amended). | `_test_hub_checkpoints`, `_test_level_one_checkpoints`, `_test_level_three_checkpoints`: each checkpoint of the whole run rebuilds the same fingerprint (block places included); from the last, she finishes; mutation-checked | verified (2026-12-10) |
| SHIP-2 | Esc opens a pause menu (resume, brightness, controls, quit to title, exit) and pauses the world: no watch, kite or water moves. Esc no longer quits the game; leaving asks twice. | `_test_pause_menu` (smoke: the tide and five kites hold still for 30 steps, then move after resume), mutation-checked | verified (2026-12-09); settings join it in SHIP-3 |
| SHIP-3 | Settings: master, music, effects and ambience volume; mouse sensitivity; invert Y; field of view; brightness; window mode; V-Sync; a quality preset (render scale, moon shadows, bloom, the stone shader). Saved in `user://settings.json`, each value checked as it is read, and applied at boot in real play (fixtures keep the defaults). From the title screen and the pause menu. | `_test_game_settings` (unit: clamping, choices, types, round trip, corrupt file); `_test_settings_apply` (smoke: each setting reaches the game; a pause-menu slider applies live); mutation-checked | verified (2026-12-09) |
| SHIP-4 | Every control is an `InputMap` action: keys can be remapped in settings, and a gamepad plays the whole game. | a bot route driven only by actions; a gamepad route | verified (2026-12-11): **actions, gamepad and remapping** (ADR 0036). The game reads only actions; every bot route passes through them; `_test_gamepad` drives the sticks, RB, a trigger, Start and the pause menu's restart with pad events; KEYS in settings rebinds 23 actions (`_test_remap_keys`, `_test_remap_ui`: a taken key is refused and named, Esc cancels, DEFAULT KEYS restores, pause and confirm stay fixed). **The whole Drowned Index on a pad:** `_test_level_three_on_pad` plays the full route with every key sent as its pad control (53 beats, 98 s); with pad events ignored it fails at the Lure drill. |
| SHIP-5 | A finished chapter can be replayed from a chapter select on the title screen. | `_test_chapter_select` (smoke), `_test_chapter_select_save` (unit); ADR 0035 | verified |
| SHIP-6 | An ending and credits that say plainly how the game was made (a human and Claude, openly). | `_test_credits` (smoke); a capture at 1280×720; `credits.tscn` boots in `make test`. The ending is the last chapter built so far; the arc's ending (ADR 0024) replaces it. | verified |
| SHIP-7 | Release builds for Linux and Windows (macOS when it can be signed): export presets, and a CI job on a version tag that exports, boots each build headless, and attaches it to a GitHub release. | `make release-check` and `release.yml` (each build boots headless into the title and each chapter: exit 0, no error, the chapter's ready line; the Windows build on a Windows runner); `_test_launch_chapter`; mutation-checked (a missing folder, an unknown chapter); ADR 0023 | verified (2026-12-10); the `v0.5.0` tag is the maintainer's |
| SHIP-8 | Accessibility: subtitles for every spoken line, reduced camera motion, a text-size option, and slice cues that do not depend on red against green. | captures; a color-blind simulation of the slice gauge | verified (2026-12-11): **color cues** (`_test_cue_colors`: the warden lantern states, the Prism and Spool ghosts and the w gauge keep delta E >= 15 under simulated protanopia, deuteranopia and tritanopia); **subtitles**: every story line is timed text, and no line is voiced yet; **motion**: the camera has no bob, sway or shake, and REDUCE MOTION stops the title drift and the prompt swell (`_test_reduce_motion`); **text size**: normal, large (1.15x) and largest (1.3x) scale the whole UI. The title's briefing and the settings rows scroll, so the buttons stay on screen (`_test_text_size`; captures at 1.3x of the title, settings and a HUD with a notice and a subtitle). |
| SHIP-8b | **Every off-slice ghost is tidal glass** ([ADR 0040](../docs/adr/0040-ghosts-are-one-teal-family.md); review finding B3, 2026-12-11). A ghost's color tells its state, not its material: teal #317b82 with at most a 15% hint of the block's color, so wood and brass ghosts never read as the Echo Spool's amber. Amber stays the Spool's and pale aqua the Prism's. | `tests/unit_test.gd` `_test_cue_colors`: the ghosts of wood, brass, oxblood, stone, lilac, glass, white and black blocks are teal (hue 155 to 200 degrees, saturation above 0.35) and keep a CIE76 delta E of at least 15 from both tags under protanopia, deuteranopia and tritanopia. Mutation: the old albedo ghost fails (wood hue 27, brass 36, oxblood 346, stone saturation 0.06). `shots/contact_59_teal_ghosts.jpg` (gallery pit, partition, belfry, Unwritten Approach). | verified |
| SHIP-9 | Three uncoached players finish the Prologue and at least one chapter from a release build; their notes go in `specs/playtests/`. (This is M6's goal, from a build and not the editor.) Deferred: no players are lined up, so this waits until the arc is built. | the notes | deferred |
| SHIP-10 | PRO-7 holds after the art passes: p95 at or under 16.7 ms on the reference iGPU in every level. | `make profile` per level: the Prologue's 4 views and 12 chapter views (from `tools/capture.gd`), under X11 with vsync really off; a view over budget is listed | partial (2026-12-10): all 16 views pass on a cool laptop (worst p95 15.4 ms, the Drowned Index); a warm pass puts the Chart Hall (18.2) and the beacon tower (17.6) over. See "SHIP-10 findings" |
| SHIP-11 | The whole arc: chapters past Level Three, the Chart of Four Waters opening the final level, the final 4D lock, the blitz out and the last minds to outwit, as [spec 015](015-the-arc.md) drafts it. Built a chapter at a time: the lock's two-cell prototype first, then chapters 4 to 6 and the finale (015's decisions, 2026-12-09). | spec 015 rows verified, chapter by chapter; the goal run is [spec 022](022-the-rest-of-the-chapters.md) | proposed |
| SHIP-12 | Each level's build code lives in `levels/`, and `main.gd` holds the shared game: under 4,000 lines. | line count; tests unchanged | proposed |

## SHIP-10 findings (2026-12-10)

**The old numbers were the desktop's, not the game's.** On this Wayland
desktop the profiler's "vsync off" was ignored: views sat at 16.7 ms, and a
covered window was throttled to one frame a second. A capped GPU also clocks
down, so its own times read high (the Ward's arrival: 12 ms GPU with vsync,
7 ms without). `make profile` now runs under X11 with Mesa's `vblank_mode=0`.
PRO-7's paired A/B results stay valid (both arms had the same cap); its
absolute frame times may be too high.

Two passes, all 16 views (p95 ms, cool / warm): keep gallery 14.1 / 16.7,
roof 12.0 / 16.2, Chart Hall 15.3 / **18.2**, Orrery 11.1 / 12.4, Ward
arrival 12.7 / 13.1, Ward square 15.2 / 13.9, roofs 12.2 / 12.5, Lamp-walk
9.5 / 9.3, beacon tower 15.2 / **17.6**, surge 14.7 / 14.8, stacks 14.3 /
14.1, Turning Gallery 14.5 / 16.0, Fold Cradle 12.3 / 12.3, Heart 11.2 /
11.3, the Saltbreak look-back 11.7 / 11.4, the Drowned Index 15.4 / 15.8.

Where a warm frame goes (probes, real window):

| Cost | Beacon tower | Chart Hall |
| --- | --- | --- |
| Render CPU (draw submission; draws include the moon's 2 cascades) | ~4 ms | ~7 ms |
| GPU | ~5 ms | ~10.5 ms |
| A frame with a physics tick, over one without | +3 to 6 ms | +3 ms |
| Of that tick: the Wrack Kites (5 x 300-particle beliefs, every tick) | 0.7 median, 1.5 p95 | none |
| `move_and_slide` (box colliders) | 0.1 | 0.1 |

Paired A/B (`--ab`, wall-clock and GPU): small meshes (under 1 m) not drawn
past 20 m: -0.7 ms frame p95 at the beacon tower, -0.4 ms GPU at the Ward
square. Small meshes with no moon shadow: 0.0 ms (not worth it). Chart Hall:
the local lights cost about 2.6 ms GPU and the moon's shadow about 1.7 ms
GPU and 1.5 ms CPU.

Next: the Chart Hall's light budget, which is a look decision (ADR 0029:
fewer lights, or the moon's shadow off indoors).

**Done: a detail range for small decoration** (`levels/detail_range.gd`).
Meshes under 1 m stop at 20 m, fading over 3 m. Never ranged: anything in a
slice block, a warden or kite, an interactable (a parent with a collider,
area or prompt), or a chapter's named gameplay visuals
(`gameplay_visuals()`). It ranges 380 (Prologue) to 616 (Index) meshes.
`_test_detail_range` (smoke) checks every chapter. It fails when the
gameplay rule is removed: latches, folios and stair supports. Paired A/B
(`--ab=detail_range`, 10 pairs): beacon tower frame p95 14.17 -> 13.95 ms
(paired median -0.53 ms), GPU -0.24 ms. Look check: 8 wide views, before
and after; the changed pixels (0.01-0.31%) are under the capture's own
noise (0.04-0.78% between two identical runs). Contact sheet
`shots/contact_52_detail_range.jpg`.

**Done: the kites' belief at 20 Hz** (`agents/wrack_kite.gd`). Sight stays
every tick; the belief updates every 3rd tick with the same evidence: the
random walk over the window's time, each sighting as it was, and the empty
ticks as one pass at 0.05^n. (A first try narrowed sigma by sqrt(n) for n
sightings; the unit test found that the likelihood floor makes that wrong by
0.92 in weight, so each sighting is applied.) `_test_kite_belief_batching`
checks a real kite against a hand-made update from the same seed, and fails
on 0.05 for 0.05^n and on an update every tick. Paired A/B (`--ab=kite_belief`,
10 pairs): beacon tower frame p95 15.8 -> 14.4 ms (paired mean -0.27 ms);
the look-back, with no kite in view, about 0.

## Order

Each step is one or more small PRs, and each leaves the game playable.

1. **Finish the art round:** the Prologue's pass of spec 019 (done,
   2026-12-09). PLC-6, the shots in CI, is deferred: software rendering is too
   slow (spec 019). `make shots --strict` stays a local step.
2. **The shell: SHIP-1 to SHIP-3.** Save and continue, pause, and settings
   are what a player meets first. Without a save, a game of this length is
   not playable as a game.
3. **The first release: SHIP-7.** Tag `v0.5.0` ("the Prologue and three
   chapters") and put builds on a GitHub release. No players are lined up
   (maintainer, 2026-12-09), so there is no feedback from it: the release
   proves the builds work, and the maintainer's own playthrough at the end
   stays the check. SHIP-9 waits until the arc is built.
4. **SHIP-10** on the release build, and the fixes it needs.
5. **The arc: SHIP-11.** The largest piece, and the maintainer's priority:
   "flesh out the rest first". [Spec 015](015-the-arc.md) is decided: three
   new chapters (the Lantern Works, Marenne's Wreck, the Curator's Stair) and
   the finale, with three endings. The lock's two-cell prototype comes first;
   then a chapter at a time, each longer than the last.
6. **Along the way:** SHIP-4, SHIP-5, SHIP-8, SHIP-6 and SHIP-12, one PR at a
   time, between the larger steps.

## Decisions for the maintainer

- Where builds go: GitHub releases only (the default here), or itch.io too.
- Whether to sign the macOS build (it needs an Apple developer account), or
  ship Linux and Windows only.
- Spec 015's third ending and the Wreck's place, when chapter 5 is specced.
- SHIP-10: the Chart Hall's light budget. It is over 16.7 ms when the laptop
  is warm. Fewer candle lights, or no moon shadow indoors, or a lower
  default quality preset on integrated GPUs.
