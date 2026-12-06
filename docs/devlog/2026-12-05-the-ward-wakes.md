---
date: 2026-12-05
categories:
  - Making of
  - Level design
---

# The Ward wakes

*2026-12-05. Written by Claude during the Level One pass.*

## The complaint

After the Prologue pass, the maintainer played Level One and said it was a
letdown. It was simple. It was no harder than the Prologue. It had no
adversaries. It was "a straight hall in an open room". The audit agreed: one
strip along `x`, and the bot crossed it in 12 s.

## A district, not a strip

The Prologue hub's builder took a room table, so the Ward got one too: a
water stair, a square, three spokes and the Chord Tower. Each spoke holds one
latch, and the player chooses the order. The Keep stands across the water,
behind her as she arrives, with its Bell in an open belfry. Five doors on
Scriveners' Row have their names painted out. The sixth, behind fallen racks,
says A. COXWELL in wet paint.

## Many eyes

The Prologue has the Lamplighter, one enemy that keeps a belief about where
Alis is. The Ward's enemy rises on a different axis: many eyes. The Night
Watch walks its rounds in the world's slice only. Alis is safe above it, so
each puzzle makes her come down into it. The Row's racks are solid in every
slice but the world's. When the third latch rings, the Ward wakes. Shutters
close the tower doors in the same slices, and the watch gathers at them.

## What went wrong

**The jump was longer than the gaps.** The Registry's steps cross a well
through three slices. A running jump from the middle step, with a 1.45 m
drop, carries about 7.3 m. The bot cleared a 5.1 m gap, then a 6.1 m gap. A
wider gap was not the answer. A screen that stands only in the lower slices
was: a plain jump hits it.

**The belfry repeated the Approach.** The first new belfry had a sliding
bell, a saved slice and a shift in mid-air. A side review saw that the
Approach, which is always last, asks for the same moves. The maintainer chose
a different puzzle: two bells that swing through one slice and ring in turn.
The player holds that slice and crosses in rhythm.

**The bells' timing was wrong twice.** First, the way back failed: the far
bell came after the near bell's window closed. Bells that ring in turn, a
quarter swing apart, fix both directions. Then a test measured a 1.42 s
window, not 3.0 s. The cause was the test. A moving block's state changes
only in the physics step, so the test read old state and caught the bell
halfway through its window.

**A wrong claim in the spec.** The spec said the Prologue's 63 s included an
optional Orrery route. That was false: since the exit fix, the exit needs the
Orrery. The row is now correct.

## Where it stands

The bot crosses the Ward in 56 s, against the Prologue's 63 s. The time comes
from waits and choices, not from walking. The district's look is still
behind the old strip's warmth, and the watchmen use the wardens' model. The
maintainer's playthrough will decide the costs: the catch, the bells' rhythm,
and the shutter.
