# Vesperglass: The Fourth Seam

[![ci](https://github.com/zfriar/Vesperglass/actions/workflows/ci.yml/badge.svg)](https://github.com/zfriar/Vesperglass/actions/workflows/ci.yml)
[![docs](https://github.com/zfriar/Vesperglass/actions/workflows/docs.yml/badge.svg)](https://zfriar.github.io/Vesperglass/)

**A first-person heist through the fourth dimension.** Alis Coxwell is a jewel
thief who can step sideways out of the world. Walls that stop everyone else are
only walls in *this* slice of space; shift along `w` and the Keep rearranges
itself around her.

![Vesperglass Keep above the black tide](docs/images/title.jpg)

**Desktop only:** clone it and run `make godot` (Godot 4.7.2).

[Docs site](https://zfriar.github.io/Vesperglass/) · [Devlog](docs/devlog/README.md)

> **Work in progress.** This is an in-development game, not a release, and
> `main` changes often. It is built for detail on the desktop; there is no
> browser build ([ADR 0015](docs/adr/0015-desktop-only.md)).

## The idea

You move in `x`, `y` and `z` as in any first-person game. **Q** and **E** move
you in a fourth direction, `w`. You see one three-dimensional slice of a
four-dimensional building: the slice you stand in. When you shift, a wall
becomes a doorway, a stair appears from nothing, and a bridge slides through
space under your feet. Your Seamfinder goggles show the slice you are in and
show what lies beyond it as ghosts.

Most of the Keep's guards live in three dimensions. The one that matters does
not.

![On the clerestory roof, the Seamfinder lens and the teal tide-glass pane](docs/images/roof.jpg)

## The Prologue: Vesperglass Keep

A night heist through one connected building, about ten minutes.

- **Arrive on the roof.** The Keep's spires, the Fourfold Rose, a jewel
  clerestory with one pane of teal tide-glass. Nobody tells you how to get in.
- **Learn `w` by doing.** The gallery's partition opens in one slice only; its
  stairs exist in others.
- **The Orrery Wing.** A rotating tesseract and slanted spans that slide as
  you shift. A tide stone drifts through `w`, and a last span rides the tide.
  Five records tell of the surveyors who built the Keep.
- **The Bell.** Leap and shift up slice steps into the bell loft. The second
  seal waits on a high corbel. To reach it, ride the Bell's Throat, a
  hypersphere that grows as you shift, and change slices in mid-air.
- **The Lamplighter.** Take the first seal and a warden wakes below. Its
  lantern sees only one band of `w`. It cannot see you, so it *believes*
  where you are, from what it saw and heard. It plans its patrol from that
  belief. Hide in another slice and it walks straight past you.
- **The Folded Heart,** and out through the sea gate.

![The Chart Hall under the Bell, with the Chart of Four Waters and a jewel window](docs/images/hall.jpg)

## After the Prologue

The heist goes on through three chapters, each harder than the last, and each
earns Alis one more 4D tool:

- **Level One: the Unwritten Ward,** a district folded out of every map: a
  square, Scriveners' Row, the Registry over its well, a belfry and the Chord
  Tower. Three latches, one in each spoke, in any order. The **Night Watch**
  still walks its rounds in the world's slice; one latch can be tuned only
  there. The **Echo Spool** remembers a slice so you can see it from another.
- **Level Two: the Saltbreak Causeway,** over the black tide to the Outer
  Beacon. The **Phase Anchor** marks safe ground and recalls you to it;
  **Fold Chalk** makes one block solid in every slice.
- **Level Three: the Drowned Index,** a library maze watched by wardens who
  each see one band of `w`. The **Hypersphere Lure** draws them across
  slices; the **Rotor Gauntlet** turns a 4D cradle, and the order of turns
  matters.

Finish a chapter and Enter takes you to the next. `make level-one`,
`level-two` and `level-three` start one directly. The chapters are not yet
dressed to the Prologue's standard.

## Controls

| Keys | Gamepad | Action |
| --- | --- | --- |
| Mouse, WASD | Right stick, left stick | Look, move |
| **Q / E** | **LB / RB** | Shift down / up in `w` |
| Space or J | A | Jump |
| F | X | Use what is in front of you: read a record, tune a latch, turn a sluice, cast the Seam Echo |
| G | Y | Parallax Prism: tag nearby off-slice ghosts with their `w`-bands |
| T, Backspace | D-pad left, Guide | Echo Spool: remember the slice you stand in, forget it |
| C, X | Right stick click, left stick click | Phase Anchor: mark safe ground, recall to it |
| V | D-pad right | Fold Chalk: a block solid in every slice (V again lifts it) |
| B | B | Hypersphere Lure: throw it |
| Z, K | LT, RT | Rotor Gauntlet: turn a cradle in the `xw` or `zw` plane |
| M, N | Back, D-pad down | Map; download the full chart at a cartography station |
| H | D-pad up | Field log: the controls you have earned, the brief, earlier messages |
| R | (pause menu) | Restart from the checkpoint |
| [ / ] | (settings) | Darker / brighter |
| Esc | Start | Pause: resume, settings, quit to title |
| Enter | A | After a chapter: go on |

Every control is an action (`controls.gd`), so the keys and the gamepad do
the same things.

## Play a build

Each version tag (from `v0.5.0`) has Linux and Windows builds on the
[Releases](https://github.com/zfriar/Vesperglass/releases) page. Unzip and run
`vesperglass.x86_64` or `vesperglass.exe`. The builds are not signed, so
Windows can ask you to confirm.

## Run it locally

Install [Godot 4.7](https://godotengine.org/) and put it on your `PATH`, then:

```sh
make godot              # title screen, then the Prologue
make godot GODOT=godot4 # if your executable has another name
make release-check      # export the builds and boot each chapter
```

The Python dev tools (art generators, tool tests, docs) need Python 3.12 or
newer, for example from `uv python install 3.12`; `make venv` sets them up.

## The math is real

The fourth dimension is not a visual effect. The Keep is built from 4D shapes.
You see their cross-section at your `w`, and collision follows that slice. The
warden is a real partially observing agent:

- **Slices, rotations and hyperspheres:** 4D vectors, rotations in six planes,
  and what a tesseract or hypersphere looks like one slice at a time.
- **The Lamplighter:** a particle-filter belief over Alis's `(x, z, w)` and
  value iteration over the room graph.
- **The tools:** the Lure's reach is a hypersphere's section, and the Rotor
  Gauntlet's turns are rotations in SO(4) that do not commute.

A C++ learning track of nine Catch2 lessons teaches each idea
([LEARNING.md](prototype/cpp-console/LEARNING.md), `make learn`).
[The math of Vesperglass](docs/guides/the-math.md) maps each idea to the game
code.

## How it is made

Vesperglass is an attempt at a genuinely good indie game, made in the open by
one person and an AI working together.

The maintainer sets the direction, plays every build and makes the calls, and
is the first to say they are not an artist. Claude, Anthropic's AI model,
works through Claude Code. It writes most of the code, the tests and the
documentation. It also writes the generators in `tools/` that make the game's
textures, skies, stained glass and sound. **Every asset is original and generated by
code** you can read, run and change (`make art`).

It is also an experiment in how far careful process can carry a human and AI
team:

- **Written specs with measured evidence** ([specs](specs/README.md)).
- **Bots that play the levels with real key presses** to prove each route can
  be finished, every time the tests run.
- **A record of every significant decision and why** ([ADRs](docs/adr/README.md)),
  including what went wrong; the [devlog](docs/devlog/README.md) tells the
  story as it happens.

## Contributing

Contributions are welcome in any role: playtesting notes, level ideas, art
direction, music, code. The most useful thing right now is to play it
(`make godot`) and open an issue saying where you got stuck, lost or bored.

For code, read [CONTRIBUTING.md](CONTRIBUTING.md). In short:

```sh
make hooks   # once: leak scan and affected checks on commit, full CI on push
make test    # Godot import, scene boots, unit, property, smoke, traversal bots
make ci      # everything CI runs
make help    # every other target (art, shots, profile, docs, prototype)
```

Work happens on feature branches that are squash-merged into `main`.
[ART_DIRECTION.md](ART_DIRECTION.md) holds the mood board and palette.
[HANDOFF.md](HANDOFF.md) says what is in progress and which decisions are open.

## License

Vesperglass is free and open source under the [MIT License](LICENSE): code,
generated art and audio alike.
