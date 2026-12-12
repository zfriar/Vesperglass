---
date: 2026-12-12
categories:
  - Making of
  - Process
---

# A rock under the Keep

*2026-12-12. By the maintainer, drafted by Claude.*

Yesterday two reviews ended in eight decisions. Today five small changes
started to build them. Each one is a pull request of its own, with a test
that fails when the change is taken out and a contact sheet of before and
after.

<!-- more -->

## A quieter first frame

The player review found three panels on top of each other at the start
of the Drowned Index: the field directive, a radio line, and a notice of
nine lines. Together they covered up to 40% of the frame, and the notice
taught two tools that the player did not have yet. The Prologue already
did this correctly: two lines on screen, and the full brief in the field
log. Now each chapter does the same
([spec 004 HUD-7](https://zfriar.github.io/Vesperglass/specs/004-hud/)).
The Index brief also had an old line. It said that a sighting resets the
descent, but since
[ADR 0039](https://zfriar.github.io/Vesperglass/adr/0039-an-index-sighting-returns-to-a-latch/)
a sighting sends her back to her last foothold.

## Foundations that reach the sea

The architecture review found that the Keep stood on nothing. Its
plinths stopped at y -9, which is 4.5 m above the tide. They were also
narrower than the walls, and an 0.8 m gap ran under every wall. Three
changes fixed this
([ADR 0044](https://zfriar.github.io/Vesperglass/adr/0044-sea-fortress-walls/),
[ADR 0043](https://zfriar.github.io/Vesperglass/adr/0043-one-site-plan/)):

- The plinths and the north wing's walls now go below the tide and carry
  the walls.
- The Ward's sea wall and the lamp-walk post have footings. On the
  Saltbreak causeway, the Loft yard and the low outer stairs have
  footings too.
- In the Prologue, a rock of three ragged tiers now stands under the
  Keep. It goes from below the tide up to just under the undercroft
  arcade.

The rock is one step. Its tiers look a little like terraces, so a
sculpted cliff can come later. That is a question for the maintainer's
eye, and it is in the handoff.

## A test that could not fail

The first foundation test measured the bounds of each plinth, and it
passed when the old depth was put back. The cause was the dressing
merge (PRO-7), which joins each plinth with its wider skirt, and the
skirt was already deep enough. The test now also checks the depths that
the builders use, and the mutation fails as it should. This is the
reason for the rule: a test is not done until a deliberate mistake
breaks it.

## Twins without names

On the causeway, two sluice pillars had the same name, and so did two
arches and their piers. Godot gives the second node of a name a
generated name, such as `@Node3D@123`. The footing pass found blocks by
name, so it did not find the second of each, and those blocks stood in
the air. They now have names of their own, and a test makes sure that
each name on the footing list matches exactly one block.

## A clue you read, not a sign that tells you

[ADR 0042](https://zfriar.github.io/Vesperglass/adr/0042-clues-are-diagrams/)
says that a clue is an object of the keep, not floating text. The Turning
Gallery is the first room. The four lines of text over its cradle are
now an engraved plate on a lectern. The plate shows the chasm's two
edges, the pivot, the bridge where it hangs, a quarter arc, and, in
verdigris, where the crossing needs it. It has no words. When Alis gets
to the cradle, she copies the exact values into the field log. The Fold
cradle is the next room. The playtest question is in the handoff: can
players solve the turns with the field log closed?

## What is next

- The site transforms of ADR 0043: each chapter shows the real Keep at
  true scale and at its true bearing, and only the Prologue builds the
  Prologue's islands.
- The Fold cradle's plate.
- Wear per place: footpaths through doorways, damp near the sea, and
  soot above lamps.
