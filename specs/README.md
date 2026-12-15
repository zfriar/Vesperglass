# Specs

Vesperglass is developed spec-first. A change starts here: write or amend the
spec, then make the code and tests satisfy it. Tests and tools name the spec
IDs they prove (e.g. `# spec: ORR-3`), so `grep -rn "ORR-3"` finds the evidence.

## Elephant and goldfish

Two kinds of project memory, kept apart on purpose.

- **Elephant** memory never forgets. It is the durable record a new session (or
  a new person) needs to continue the work: `specs/`, `HANDOFF.md`, `README.md`,
  `ART_DIRECTION.md`, generators in `tools/`, tests, and the before/after contact
  sheets in `shots/`. Elephant files are committed, reviewed, and changed only
  deliberately, with the reason in the commit or the spec.
- **Goldfish** memory is allowed to forget. It is working state for one session:
  raw captures (`shots/*/`), logs, scratch scripts, profiler dumps, `.godot/`.
  It is regenerated on demand (`make shots`, `make test`) and is never committed.
  If something learned in goldfish memory matters later, promote it: write it
  into a spec or `HANDOFF.md`.

Rule of thumb: if losing it would make the next session repeat an investigation,
it is elephant.

## Spec format

Each file is one area. Every requirement has:

- an **ID** (`AREA-n`), never reused or renumbered;
- a one-line **requirement** stated so it can be checked;
- its **evidence**: the test, tool, or review that proves it;
- a **status**: `proposed`, `verified`, or `decision-needed`.

Requirements that need a design decision (not a bug fix) are marked
`decision-needed` and also listed in `HANDOFF.md` under "Decisions needed".

## Index

| File | Area |
| --- | --- |
| [000-vision.md](000-vision.md) | North star, pillars, milestones and the feedback loop |
| [001-vertical-slice.md](001-vertical-slice.md) | Definition of done for the Prologue slice |
| [002-renderer.md](002-renderer.md) | Compatibility renderer feature contract and light budget |
| [003-look.md](003-look.md) | Measurable visual targets and the shot set |
| [004-hud.md](004-hud.md) | HUD, crosshair, hands, notices, subtitles |
| [005-traversal.md](005-traversal.md) | Prologue critical path and Orrery Wing completability |
| [006-audio.md](006-audio.md) | Mix, loops, reactive layers |
| [007-performance.md](007-performance.md) | Frame-time budget |
| [008-quality.md](008-quality.md) | Unit, integration and property tests; never leak; CI and docs |
| [009-level-design.md](009-level-design.md) | Level design: loops, progression, landmarks, a Keep with identity |
| [010-sellable-prologue.md](010-sellable-prologue.md) | The overnight goal: a Prologue good enough to sell |
| [011-atmosphere.md](011-atmosphere.md) | Atmosphere: the look measured against the mood board |
| [012-story-and-level-pass.md](012-story-and-level-pass.md) | Story and level pass: the entrance, the script in the hub's order, tightening, harder puzzles |
| [013-gadgets.md](013-gadgets.md) | Gadgets: the 4D tools Alis earns, one chapter at a time |
| [014-review-pass.md](014-review-pass.md) | Review pass: the world's slice, the job dossier, the look, ranked |
| [015-the-arc.md](015-the-arc.md) | The arc (proposed): chapters, the Four Waters, the final lock, the blitz, the bosses |
| [016-level-one-pass.md](016-level-one-pass.md) | Level One pass: the Unwritten Ward as a district with hub, spokes and the Night Watch |
| [017-six-lens-review.md](017-six-lens-review.md) | Six-lens review: Level One read by six reviewers, ranked |
| [018-full-length-chapters.md](018-full-length-chapters.md) | Full-length chapters: a third act for each chapter, a drill for each tool |
| [019-each-level-a-place.md](019-each-level-a-place.md) | Each level a place in the keep: roofs, character, gates in brass |
| [020-a-game-you-can-ship.md](020-a-game-you-can-ship.md) | A game you can ship: save, pause, settings, builds, playtests, the arc |
| [021-split-main.md](021-split-main.md) | Split main.gd: move code into `levels/`, `hud.gd` and `progress.gd`, not state |
| [022-the-rest-of-the-chapters.md](022-the-rest-of-the-chapters.md) | The goal run: chapters 4 to 6 and the finale, on main, inside the architecture rules |
| [100-cpp-learning-track.md](100-cpp-learning-track.md) | C++ prototype as a tested learning track |
