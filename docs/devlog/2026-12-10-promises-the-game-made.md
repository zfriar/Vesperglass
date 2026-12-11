---
date: 2026-12-10
categories:
  - Making of
  - Shipping
  - Learning
---

# Promises the game made

*2026-12-10. By the maintainer, drafted by Claude.*

After the release work, we read the HANDOFF file line by line. We looked for
places where the game says one thing and does another. We found more than we
expected. This entry is about those promises, and about the lessons that keep
the math honest.

<!-- more -->

## "Restart from the checkpoint"

The controls said that `R` restarts from the checkpoint. It restarted the whole
chapter. A fall in the Prologue or the Index did the same: "The heist restarts
from the entrance." The relics, seals and cradles that Alis had were lost.
Levels One and Two already returned her to the checkpoint, so the chapters did
not agree.

ADR 0031 records the fix:

1. **A fall** now returns her to the last checkpoint with everything she has,
   in every chapter.
2. **`R`** builds the chapter again and restores the last checkpoint's
   snapshot. This is the same path as CONTINUE on the title screen, and that
   path has tests at every checkpoint.

One thing here was not ours to decide alone. A fall that keeps everything is
easier than before, and the game is meant to be hard. The ADR now lists the
choices for the maintainer, with a harsher one that is one line away: a fall
that reloads the checkpoint, as `R` does.

We did not restore the snapshot onto the live chapter. A restore only adds what
the snapshot holds, so a relic taken after the checkpoint would stay taken. A
new build of the chapter has no such problem.

## Caught before you can move

A probe stood Alis still at each chapter's spawn for 60 seconds. In the Index,
a warden walked to her and caught her in 3.7 seconds. A player who reads the
opening notice loses the chapter. Now the Index's wardens hold their posts
until she first moves (ADR 0034). The test stands still for a minute, then
takes one step and sees the rounds start.

## A chapter select that keeps your save

SHIP-5 asks for a chapter select. The first design had a problem: each chapter
saves when it starts. If you play Chapter One again, it writes over your save
in Chapter Three. ADR 0035 adds a `furthest` chapter to the save. A replay
writes nothing until you go past that chapter. The test plays a chapter again
from the title, then reads the save: the Saltbreak is still there, at its
checkpoint, with the lens taken.

## Credits that say how it was made

The last chapter now ends in credits (SHIP-6). They say what the README says:
one person and an AI made this, in the open. The maintainer makes the calls.
Claude writes most of the code, the tests and the documentation, and the
programs that make every texture and sound. The credits also give Godot the
attribution that its license asks for.

## Colors you can tell apart

SHIP-8 says that cues must not depend on red against green. We had not tested
that. Now a unit test simulates protanopia, deuteranopia and tritanopia for
each pair of colors that carries meaning: the warden's lantern states, the two
ghost tints, and the w gauge. Every pair stays apart. The test first proves
that it can fail: a plain red and green merge for a deuteranope.

The weakest pair is not a color-blindness problem. The warden's patrol and
search lanterns are close for everyone. That question goes to the playtests.

A reduce-motion setting came with it. The camera has no bob or shake, so the
setting has little to stop: the title's drift and the swell of a new prompt.
Text size is still to do, because the title screen does not fit at a larger
scale. The HANDOFF file gives the numbers.

## The lessons catch up

The learning track had nine C++ lessons and no lesson on drift and shear. The
Orrery and both tides use them. Lesson 10 adds them, and lesson 09 now shows
why the kites can batch "I looked and saw nothing" but cannot batch "I saw her".

The new idea is **golden values**. One file, `tests/golden/motion.txt`, holds
inputs and expected outputs. The C++ lesson checks the model against it, and a
Godot unit test checks the game against it. If someone changes the formula on
one side only, a test fails. Before, the lessons and the game could drift
apart without a sign.

CI now builds the C++ with `-Werror`. The spec said "no warnings" from the
start. Now a warning fails the build.

## What went wrong

A smoke test from the first prototype said: "Death should restart the heist
and reset its objectives." ADR 0031 reverses that rule, so the test failed. We
changed the test to check the new rule, and the PR says why. A test that
records an old decision is not wrong. It shows where a decision changed, and
the change must be said aloud.

A PR check failed for a heading: `## Evidence (each mutation-checked)` is not
`## Evidence`. The template check is strict. That is correct.
