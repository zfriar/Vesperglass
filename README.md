# Vesperglass: The Fourth Seam

> **Work in progress.** Vesperglass is an in-development game, not a release.
> Expect breaking changes on `main` until the first tag. See
> [CONTRIBUTING.md](CONTRIBUTING.md) and the [specs](specs/README.md).

## How Vesperglass is made

Vesperglass is an attempt at a genuinely good indie game, made in the open by
one person and an AI working together.

The maintainer sets the direction, plays every build and makes the calls, and
is the first to say they are not an artist. Claude, Anthropic's AI model,
working through Claude Code, writes most of the code, the tests, the
documentation and the generators in `tools/` that produce the game's textures,
skies, stained glass and sound. Every asset in the game can be traced to code
you can read, run and change.

It is also an experiment in how far careful process can carry a human and AI
team: written specs with measured evidence ([specs](specs/README.md)), bots
that play the levels with real inputs to prove they can be finished, and a
record of every significant decision and why it was made
([decision records](docs/adr/README.md)). That record includes what went wrong,
and the [devlog](docs/devlog/README.md) tells the story as it happens.

Contributions are welcome from anyone, in any role: playtesting notes, level
ideas, art direction, music, code. Start with [CONTRIBUTING.md](CONTRIBUTING.md).

The Godot 4 game follows Sera Vey, a jewel thief who can move through a fourth
spatial dimension. Move normally in `x`, `y`, and `z`, then shift in `w` to
change the three-dimensional slice of the world around you. The Seamfinder HUD
tracks Sera's slice and previews geometry beyond it. Most people and security
systems remain bound to three dimensions.

The original C++ terminal game remains under `prototype/cpp-console/` as a
playable prototype and reference for the original mechanics.

## Run the game

Install the Godot 4 editor and make its executable available on your `PATH`,
then run:

```sh
make godot
```

The title briefing opens first; choose **Begin Heist** to enter the prologue.
Its original title illustration frames Vesperglass Keep above the black tide,
with offset slice contours suggesting the fourth dimension.
Launch any chapter directly with:

```sh
make level-one
make level-two
make level-three
```

If Godot is named `godot4` or installed outside `PATH`, provide its executable:

```sh
make godot GODOT=godot4
make level-two GODOT=/path/to/godot
make level-three GODOT=/path/to/godot
```

The prologue heist is to steal the Folded Heart, recover two resonance seals,
and escape through the extraction fold. Its ending offers **Enter** to continue
into Level One. The Ward leads to the Saltbreak Causeway; reaching its beacon
opens the descent into the Drowned Index. The optional Curator's Specimen is
hidden off the prologue route.

## Controls

- **Mouse**: look around through Sera's goggles
- **Arrow keys / WASD**: move relative to the view
- **Q/E**: shift in the fourth dimension
- **Space / J**: jump
- **G**: pulse the Parallax Prism to tag nearby off-slice structures with
  their `w` ranges and bearings
- **T**: store the current cross-section in the Echo Spool; remembered
  off-slice geometry appears in amber. Press **Backspace** to clear it.
- **C**: place or move a Phase Anchor while standing on solid ground. Its
  bearing and `w` offset guide you back; it does not teleport.
- **M**: open the Seamfinder field map. It remembers explored space as you
  move; map-download stations reveal the complete current-level chart with **N**.
- **H**: pause and open the field log to review recent guidance and story
  messages; scroll to older entries. Press **H** or **Esc** to close it.
- **F**: tune a nearby Echo Latch in Level One
- **F**: cast the collected Seam Echo in Level Three
- **F**: read a record at a lectern in the Orrery Wing (Prologue)
- **R**: restart the current level
- **[ / ]**: darken or brighten the scene (the Keep is lit like a night
  scene; this is a built-in comfort setting and is remembered across levels)
- **Esc**: close the map, release the mouse, or quit. Click to recapture.

The first-person HUD is presented as the Seamfinder's goggle lens. Its reticle,
slice gauge, field directive, and Parallax Prism readout keep the fourth
dimension legible without covering the view. Ghost geometry previews off-slice
objects; only geometry intersecting Sera's current slice is solid. The prism
temporarily brightens nearby ghosts and annotates their slice bands.
The map uses a compact overhead projection: discovered spaces remain charted
for the run, current-slice structures appear in teal, and known off-slice
structures appear in amber. Each chapter has an optional, clearly marked
cartography station that downloads its full layout.
When a console is in reach, the HUD explains the exact sequence: press **N** to
download the chart, then **M** to open it. Short-lived story and tutorial
notices are retained in the field log so they can be reread.

The prologue teaches safe slice-shifting before the multi-level routes begin.
Its opening gallery is deliberately forgiving, with a continuous floor,
visible ghost partition, reachable survey console, and optional side annex.
The Prism, Spool, Anchor, and map are available from the start; notices explain
each tool when first used or encountered.

## Chapters

### Prologue: The Bell Under the Keep

The first gallery is a safe calibration lesson: read the ghosted partition,
shift until it opens, then explore the gallery's raised, slice-specific stairs.
The continuous floor keeps the statues and displays grounded while the
partition makes changing slices essential. A side doorway leads to the
Parallax Annex, where three phase-specific steps trace a route through low,
middle, and high slices; use the prism to read their order. Search for an
off-route Curator's specimen before finding a slice that bypasses the doorless
vault. Steal the Folded Heart, recover both resonance seals, and escape. At the Bell's Throat,
the seal's middle slice reveals a line about cross-sections; the high slice
exposes a new shelf and a message addressed to Sera. The spatial change is also
the story reveal. Falling restarts the heist and resets its objectives.

### Level One: The Unwritten Ward

The Ward builds on the prologue's calibration: three Echo Latches combine
ghost-reading, displaced routes, and a narrow slice overlap. The player must
infer how each puzzle differs rather than repeat a single stair solution.
Their notes open the Chord Gate; beyond it, Sera must read the Bell's sweep
and a ghost landing to time the final crossing. Checkpoints after tuned
latches preserve progress on a fall. There are no enemies in this chapter:
the architecture and the Ward's secrets are the opposition.

### Level Two: The Saltbreak Causeway

Leave the Keep for an exposed bridge above the black tide. The route to the
tide-isle checkpoint reinforces slice-shifting, then the Fourfold Helix asks
for longer midair changes between elevated decks. The raised side plinth and
the causeway's upper and lower branches reward looking away from the obvious
route; two optional records tell why the distant beacons are arranged as a
path. There is no combat; falling returns Sera to the departure pier or
tide-isle checkpoint, preserving recovered records.

### Level Three: The Drowned Index

The Index is a serpentine catalogue maze of saltstone partitions, brass-bound
shelves, tide-glass inlays, and archive lanterns. Alternating walls, phase
baffles, and a sliding cross-section make the route change with `w`.

Three Index Wardens patrol fixed `w`-slices. They are non-combat observers:
they spot Sera only when her slice intersects theirs, she enters their forward
view cone, and no maze wall blocks their line of sight. Being seen restarts the
whole chapter and clears its folios. Recover three folios and reach the lower
archive in its upper slice.

The one-use Seam Echo projects a false cross-section to distract nearby
Wardens for a few seconds. Its prism is somewhere in the catalogue aisles;
search for it and press **F** when you need the distraction.

The challenge rises from a safe, explicit calibration, to combined spatial
puzzles, to route-finding under pressure, and finally to stealth where a
mistake restarts the descent. Mission goals and consequences are stated up
front; optional finds are counted, but their locations are left for players
to discover.

The folios reveal that the Index was deliberately removed from the Keep's
maps. Its catalogue names Sera as the witness who will choose whether the
hidden routes are restored, deepening the mystery around the client who hired
her.

See [ART_DIRECTION.md](ART_DIRECTION.md) for the mood board, palette, and
environment art direction.

## The Orrery Wing (optional, Prologue)

Through the Parallax Annex a hidden wing teaches the idea the whole game rests
on: **a slice is not a picture, it is a place that moves.**

- **The tide stone** drifts through `w` over time. You cannot wait on a solid
  slice; you have to stand where the stone *will be*.
- **Slanted spans** are planks leaning into `w`. As you shift, the bridge
  *slides through space* (and carries you if you stand on it). One leans away
  from you, the next comes to meet you when you descend.
- **The crosshair** names any off-slice structure you look at, its `w`-band,
  and the shift (Q/E and how far) that will make it solid.
- **The Orrery** is a real rotating tesseract; shifting turns it. Five records
  on lecterns (F) tell the story of the surveyors who built the Keep. Reading
  all five awakens it and rings the fourth note.

Radio lines from the client and Sera's replies trigger on real events (first
shift, finding the hidden wing, taking the Heart, tuning latches, the folios).

## Audio

All sound is original and synthesised (`tools/gen_audio.py`, part of
`make art`), built on the story's four-note chord D-F-A-E. It includes seamless
ambience for the Keep, the Saltbreak and the Index, a modal score with a bell
motif, footsteps, landing and jump, shift sweeps, a seam hum whose pitch rises
with `w` (you can hear which slice you are in), grinding stone as slices move,
and a positional hum at the extraction fold.

## Look and art pipeline

The Keep is lit as a moonlit night scene: a baked storm sky with a shadow-casting
moon aimed from the same direction as the moon in that sky, a filmic tonemap with
bloom, cool tide-coloured fog, warm flickering candle and lantern pools, backlit
stained glass with moonlight shafts and coloured floor pools, drifting dust, a
glossy normal-mapped tide that mirrors the sky, and glowing-edged ghost geometry.
Stone, mosaic, vault enamel and brass use tileable PBR sets (albedo, normal,
roughness, and metallic for the vault) with mipmaps and anisotropic filtering.

All of this art is original and generated, so it is reproducible and tweakable:

```sh
make art        # regenerate textures, sky, window, banner and title art
make import     # (runs automatically before launching) import new art
```

`make art` needs `python3` with `numpy`, `scipy`, `pillow` and `playwright`
(with Chromium) installed; the generators live in `tools/`. Rendering settings
(tonemap, bloom, fog, light energies) are in `_build_environment` in `main.gd`.

## Validate and test

```sh
make test
```

This runs Godot's headless editor import, starts the title screen, and checks
the title-to-prologue briefing, the required calibration jump, the Bell's
Throat slice reveal and midair crossing, campaign objectives, Level One's
latch/checkpoint/slice-gate progression,
Level Two's slice-specific causeway, checkpoint, and optional chart, and Level
Three's maze, patrol visibility, line of sight, Seam Echo, and full-restart
behavior, along with procedural architecture and imported art assets.

The automated checks do not replace testing with a new player. Let them use
the title briefing and in-world calibration, but do not coach beyond those
prompts. Observe whether they can predict what a shift will change, then find
the optional specimen and read the Bell's story without being directed to it.
Record where they hesitate before coaching.

## C++ prototype

The console prototype is optional and can still be built and tested:

```sh
make prototype
make prototype-run
make prototype-demo
make prototype-test
make learn          # CMake + Catch2 learning-track lessons
```

The prototype doubles as a learning track: six Catch2 lessons that teach the
4D model step by step. See
[prototype/cpp-console/LEARNING.md](prototype/cpp-console/LEARNING.md).

Run `make help` to see all available targets.
