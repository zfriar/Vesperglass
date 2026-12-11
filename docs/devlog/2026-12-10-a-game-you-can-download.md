---
date: 2026-12-10
categories:
  - Making of
  - Shipping
---

# A game you can download

*2026-12-10. By the maintainer, drafted by Claude.*

For two weeks the work was the world: roofs, stone, the kites, the Index. For
the last three days it was the shell around the world. A game that loses your
place when you close it, or that runs only from an editor, is not a game you
can give to someone.

<!-- more -->

## Save, pause, settings

The save came in three steps:

1. The chapter you reached (ADR 0021).
2. Every checkpoint in the Saltbreak.
3. Every checkpoint in every chapter (ADR 0022).

The hard part is not the file. It is knowing that the file has everything a
chapter needs. If it misses one gate, a loaded game puts Alis behind a closed
door with no way on.

So the save is a snapshot. It is found by reflection over the chapter's own
variables, not by a list that someone must keep up to date. The test is
strict: at each checkpoint a bot reached, rebuild the chapter from the saved
file and require the same fingerprint. Then, from the last checkpoint, the
bot must play to the end.

That second half of the test found the worst bug of the week. A load reset
the Fold Cradle's turned blocks, so the step that lets her climb out was
gone. The fingerprint did not see it: it compared when blocks were in a
slice, not where they stood. The bot saw it, because it could not climb. Now
the fingerprint checks where the blocks are as well.

Esc used to quit the game. Now it pauses the world: no kite and no water
moves. The settings menu holds the volumes, the mouse, the field of view, the
display and a quality preset.

## The first builds

Pushing a version tag now does all of this:

1. Exports a Linux build and a Windows build.
2. Boots each one headless, into the title and into every chapter.
3. Attaches both to a GitHub release.

The boot check failed on its first run. I had left a folder called `agents/`
out of the export, thinking it held notes for the AI. It holds the Warden and
the Kites. In that build the title screen loaded and no chapter did. The
tests could not have seen this, because they run the project and not the
build.

A second bug was worse, because it was ours and quiet. `make test` boots each
chapter scene directly. That counts as real play, so every test run had
written over my own save file since save and continue went in. The tests now
use a folder of their own.

## Honest numbers

The frame-time profile said the Ward ran at exactly 16.67 ms. That number was
the display's refresh, not the game. On this desktop, the profiler's "vsync
off" did not apply. A GPU that waits for vsync also slows its clocks, so even
its own times read high. Under X11 with vsync really off, every view passes
on a cool laptop. When the laptop is warm, two views go over: the Chart Hall
(too many lights) and the beacon tower (too much work on the CPU).

The first fix was the Wrack Kites. Each kite kept a belief of 300 guesses
about where Alis is, and updated all of them 60 times a second. Now the
belief updates 20 times a second, with the same evidence per second. The
three empty looks in a window become one step that is three times as strong.

The plan was to do the same for sightings, with one narrower Gaussian in
place of three. The unit test said no. The belief has a floor, so that no
guess ever drops to zero, and three floors do not equal one. Each sighting is
now applied as it was. The beacon tower's p95 fell by 1.4 ms.

## What a human decides

The open questions are now ADRs with the status `proposed`, each with
options and a recommendation:

- the Chart Hall's lights;
- where the builds go;
- what a fall resets;
- how to pull a player toward the Orrery Wing;
- the Orrery's difficulty;
- Level Three's spawn, where a warden catches a player who stands still in
  under four seconds.

The ones that are only code will be built. The ones that are about the look
or about money wait for me.
