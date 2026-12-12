---
date: 2026-12-12
categories:
  - Making of
  - Process
---

# Wear that follows the world

*2026-12-12. By the maintainer, drafted by Claude.*

This afternoon finished two items of the handoff: the quiet first frame
and the wear per place. It also added the first guides from today's work.
Seven pull requests, #123 to #129.

<!-- more -->

## The directive folds away

At the start of a chapter, the field directive now shows for ten seconds
and then folds away. The lens title and the w gauge stay. A new
directive, or the H key, opens it again. Two readouts change by
themselves: the gate's pulse and the kite's countdown. They do not open
the panel again, but their first showing does
([spec 004 HUD-8](https://zfriar.github.io/Vesperglass/specs/004-hud/)).

## Four kinds of wear, one rule

Each place in the keep is worn by its own story. The values are in small
tables in `levels/stone_material.gd`, one value per place, each with its
reason:

- **Lost stones.** The sea takes the causeway's flags, and the drowned
  archive loses its floor. The Curator keeps the Keep's floors, so only
  the old mosaic has gaps.
- **Damp by the sea.** The Keep and the Ward stand in the sea, so their
  foundations are wet to a tide line, as the causeway and the Index were
  already.
- **Soot above the flames.** Each flame darkens a plume of stone that
  rises above it. The Keep's lamps burn all night under low vaults; on the
  causeway, the sea wind takes the smoke.
- **Footpaths.** The floor through each doorway is worn smooth and pale.
  The Ward's doors take a district's traffic, and the Keep's take the
  Curator's rounds.

The rule is the maintainer's: decay is an accent, not ruin. The soot
darkens the wall above a sconce by about 10%, and the footpath brightens a
doorway's floor by about 7%.

## When a picture cannot show it, measure it

The game uses the Compatibility renderer, which has no decals. So the soot
and the footpaths are in the stone shader: the level gives it a list of
lamps or doorways, and each pixel measures its distance to them.

A headless test cannot compile that shader for the real renderer, and at
first no capture view showed a flame against a wall. So each change got a
rendered probe: one wall and one lamp, or one floor and one doorway,
rendered with the effect on and off. The probe gives two numbers, at the
effect and away from it. For the soot they were -23% and 0%. Then a probe
found a real lamp with a wall behind it, in the Parallax Annex, and a new
capture view there showed -10% in the game. These numbers are in the
spec rows, and the method is now a step in the
[Wear a place](https://zfriar.github.io/Vesperglass/guides/wear-a-place/)
guide.

## Honest about what did not show

The damp tide line is at the dark waterline, and no camera view shows it
up close. The spec row says so, and the handoff asks for a close view
from the water. A change that the evidence cannot see is recorded as not
yet judged, not as done.

## Guides and a lesson

Two new guides came from this morning's work:
[Stand it on the sea](https://zfriar.github.io/Vesperglass/guides/stand-it-on-the-sea/)
(foundations, footings and the rock) and
[Engrave a clue](https://zfriar.github.io/Vesperglass/guides/engrave-a-clue/)
(clues as diagrams, numbers in the field log). The math guide has a new
step: a turn keeps length, so a cradle cannot send its block to every
point. The Fold step's plate said "5 east, 4 north", but the true answer
is also 2 far.

## What is next

- The site plan of ADR 0043: each chapter shows the real Keep at true
  scale and at its true bearing.
- The outer walls of ADR 0044 and the buttresses of the Index.
- Thicker walls and finer stair treads.
