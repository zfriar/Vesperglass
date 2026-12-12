# ADR 0048: The Saltbreak's frames are a ruined gallery, with torn roof in two bays

- **Status:** proposed (the maintainer decides; recorded 2026-12-12)
- **Date:** 2026-12-12
- **Specs:** 019
- **Source:** the architecture review (finding 10's partner, finding 11:
  "the Saltbreak gable frames read as scaffolding")

## Context
Ten pointed frames stand over the causeway (`SaltbreakChapter._dress_saltbreak`,
"Saltbreak pointed bridge frame", 10.8 m wide and 7.5 m tall, at x 4 to 50).
They have no purlins, rafters, slates or cladding, so they read as
scaffolding. The review asks for a decision: are they working sheds or
ruins? Then give them a partial roof with rafters and torn slate, or keep
only one or two as deliberate ruins.

Facts that bear on the choice:
- The causeway is open to the sky on purpose: "the kites hunt there"
  (`SaltbreakBuildings`). A Wrack Kite sees along a physics ray
  (`_kite_can_see`, `intersect_ray`). A roof without collision does not
  hide her. A roof that looks like cover but is not would read as unfair.
- The frames carry most of the Saltbreak's 196 arch joints (a smoke check
  wants at least 190), two Fourfold Rose inlays (`saltbreak_rose_relief`,
  checked as 2), and twenty sconces.
- The white joint lines on their black faces (the art review's "cracked
  glass") were moon glints, removed in spec 011 ATM-11f.

## Options considered
1. **A ruined gallery, with torn roof in two bays (recommended).** The frames
   are what is left of a covered causeway that the sea wind stripped. Keep
   all ten. Give two bays near the middle purlins, rafters and a few torn
   slates, sparse enough to read as a ruin, not as shelter (visual only:
   no cover from the kites). Break the apex of one frame near the end.
   Story: the Saltbreak was a covered way to the islet, abandoned when the
   sea took it.
2. **Working sheds with real roofs.** Roof three or four bays with slate and
   collision. The roofs become cover from the kites: a new stealth tool on
   the causeway, which changes the chapter's difficulty and its traversal
   routes (bots, kite tests).
3. **Deliberate ruins, fewer frames.** Keep two or three frames, one broken.
   Remove the rest. The arch-joint check and the sconces' count change, and
   the causeway loses its rhythm.

## Decision
Not decided. Option 1 is recommended: it answers the review (the frames
are a thing with a story), keeps the kites' open sky honest, and changes
no route.

## Consequences
- Option 1: a builder pass in `_dress_saltbreak` (purlins and rafters from
  the frames' arch profile, slates with gaps); a test that the torn roof has
  no collision and covers under half of its bays' area, so it never reads as
  shelter; captures `saltbreak_causeway` and from the sea.
- Option 2: a spec row for cover from the kites, kite tests under a roof,
  and a difficulty review of Level Two.
- Option 3: the detail checks (arch joints, sconces) change, with their
  reason.
