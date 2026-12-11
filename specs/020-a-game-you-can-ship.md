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
| SHIP-4 | Every control is an `InputMap` action: keys can be remapped in settings, and a gamepad plays the whole game. | a bot route driven only by actions; a gamepad route | proposed |
| SHIP-5 | A finished chapter can be replayed from a chapter select on the title screen. | smoke test | proposed |
| SHIP-6 | An ending and credits that say plainly how the game was made (a human and Claude, openly). | capture | proposed |
| SHIP-7 | Release builds for Linux and Windows (macOS when it can be signed): export presets, and a CI job on a version tag that exports, boots each build headless, and attaches it to a GitHub release. | `make release-check` and `release.yml` (each build boots headless into the title and each chapter: exit 0, no error, the chapter's ready line; the Windows build on a Windows runner); `_test_launch_chapter`; mutation-checked (a missing folder, an unknown chapter); ADR 0023 | verified (2026-12-10); the `v0.5.0` tag is the maintainer's |
| SHIP-8 | Accessibility: subtitles for every spoken line, reduced camera motion, a text-size option, and slice cues that do not depend on red against green. | captures; a color-blind simulation of the slice gauge | proposed |
| SHIP-9 | Three uncoached players finish the Prologue and at least one chapter from a release build; their notes go in `specs/playtests/`. (This is M6's goal, from a build and not the editor.) Deferred: no players are lined up, so this waits until the arc is built. | the notes | deferred |
| SHIP-10 | PRO-7 holds after the art passes: p95 at or under 16.7 ms on the reference iGPU in every level. | `make profile` per level | proposed |
| SHIP-11 | The whole arc: chapters past Level Three, the Chart of Four Waters opening the final level, the final 4D lock, the blitz out and the last minds to outwit, as [spec 015](015-the-arc.md) drafts it. Built a chapter at a time: the lock's two-cell prototype first, then chapters 4 to 6 and the finale (015's decisions, 2026-12-09). | spec 015 rows verified, chapter by chapter | proposed |
| SHIP-12 | Each level's build code lives in `levels/`, and `main.gd` holds the shared game: under 4,000 lines. | line count; tests unchanged | proposed |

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
