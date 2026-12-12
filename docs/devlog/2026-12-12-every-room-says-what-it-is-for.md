---
date: 2026-12-12
categories:
  - Making of
  - Process
---

# Every room says what it is for

*2026-12-12. By the maintainer, drafted by Claude.*

An architecture review found that many places in the game did not say what
they were built for. An aqueduct ran into a blank wall. Six halls of the
Index had one section. The tide engine's roof spanned 14 m with no support.
Twelve pull requests (#137 to #148) fixed most of these findings. Three
findings are a decision for the maintainer, so they are recorded as ADRs.

<!-- more -->

## Weather only under the open sky

The stone shader darkens high walls where rain runs down. It also darkened
the tall rooms inside the Keep: the Bell Tower, the clerestory and the
Orrery chamber. Now the shader gets each building's footprint and roof
height (`StoneMaterial.shelters`), and it weathers only the stone that is
open to the sky. A test points at the Bell Tower's upper wall (sheltered)
and at the loft's roof (not sheltered).

## Connections that end at a door

The aqueducts went into the Keep at blank stone. Now each one ends at a
culvert inlet with a grille, a hood and a keystone. The roofed walks end at
an oak door in a porch, with a lamp. A test finds each inlet with a physics
ray and checks that nothing solid stands in front of it.

## No blind exteriors

The Unwritten Ward's halls had flat outer walls. They now get the Keep's
skin, buttresses and lancets, from the same builder. The Ward has no
parapets, because its roofs are pitched.

## Halls with their own sections

The six halls of the Drowned Index had one section: a tube 170 m long. The
width cannot change, because the walls fix the routes. The height and the
vault can change. The Sounding Choir now rises to 16.4 m under a steep
vault. The Drift Locks stand under broad transverse arches. The traversal
test still finds 4.5 m of clear height over every place she can stand.

## An engine that looks like an engine

The tide engine now stands on three segmental arches. A pointed arch would
need a 7 m rise in a 5 m room, so the arches are shallow. A brass walking
beam hangs from them over the tide channel. Its two piston rods go down
into the water. The rods stand in the open room, so they are solid.

## A gate behind the ward

The door into the sea gate was a glass panel in a box. The ward keeps its
teal seam, as all four wards do. Behind the seam, an iron portcullis now
stands down in the doorway. When Alis takes the Heart, the portcullis
lifts into the masonry.

A test made this better. The doorway rule (LD-7) lets a closed ward stand
in a doorway, but not loose dressing. The first portcullis was loose, and
it failed 18 doorway probes. So the portcullis is part of the ward while
the door is shut. When the ward opens, the level takes the portcullis and
lifts it.

## Decisions for the maintainer

- [ADR 0047](https://zfriar.github.io/Vesperglass/adr/0047-saltbreak-outer-stair-treads/):
  treads or a ramp for the Saltbreak's outer stair.
- [ADR 0048](https://zfriar.github.io/Vesperglass/adr/0048-saltbreak-frames-sheds-or-ruins/):
  the Saltbreak's frames as a ruined gallery, or as real cover.
- [ADR 0049](https://zfriar.github.io/Vesperglass/adr/0049-slice-platform-supports/):
  chains or corbels for the floating slice platforms.
