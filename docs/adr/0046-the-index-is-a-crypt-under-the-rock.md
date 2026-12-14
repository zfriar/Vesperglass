# ADR 0046: The Drowned Index is a crypt under the rock

- **Status:** accepted (decided by the maintainer 2026-12-11; not built yet)
- **Date:** 2026-12-11
- **Specs:** 015 (the arc), 019
- **Source:** the architecture review (finding 12, question 4)

## Context
The code and story call the Drowned Index "under the keep". In Level
Two, the player reaches it through a sea entrance about 100 m out along
the causeway. Spec 015 already notes the two entrances. The review also
found that the Index's six halls share one section: a tube 170 m long
and 11.6 m wide.

## Options considered
1. **A crypt under the rock,** entered from the sea: the islet's
   entrance opens on a stair that goes back down under the rock.
2. **A separate drowned building at sea,** with its own exterior; drop
   "under the keep" from the story.

## Decision
Option 1 (the maintainer's choice). One stair resolves both claims: the
sea entrance on the causeway's islet (ADR 0043) leads down and back under
the Keep's rock to the Index.

## Consequences
- Level Three's arrival is a descent: a stair or flooded passage under
  the rock before the drowned threshold.
- The Index's halls can vary as rock-cut and built spaces: a taller,
  narrower choir; a low locks hall with transverse arches; a wider
  Turning Gallery; a crossing or chapter-house plan for the Heart. Any
  change to `IndexNave.HALLS` re-runs PLC-2's clearance checks and the
  Level Three bots.
- A lancet in the Index looks out on the rock face and the Bell Tower
  (ADR 0043's connecting marks).

## Source reconciliation (2026-12-13)
The accepted descent is not present in the current builders. In Level Two,
`IndexNave.SEA_ENTRANCE` places the sea-door wall at x=94.6 and its exterior
footprint at x=94.2–148.0. The named Saltbreak tide-isle platform occupies
x=18.9–24.7. Under the current unrotated Saltbreak frame, the sea door is 93.6 m east of
the causeway head; the named tide-isle centre is 20.8 m east, leaving 72.8 m
between that platform and the door. There is no separate terrain footprint
for an islet at the door. Level Three builds `IndexNave.DROWNED`
in its own local frame from x=-0.4 to 170.2 and starts Alis near x=1. The
chapter transition from the Level Two exit at x=146.4 does not build a stair
or map these frames.

Level Three builds a local blackwater plane and the interior nave, but does
not place the Keep rock, the shared coast vista or a view through to the Bell
Tower; the accepted lancet landmark is also absent.

Do not solve this with an arbitrary translation: first settle the causeway,
islet and sea-door site anchors in ADR 0043, then design the descending route
and align the crypt beneath the actual Keep rock. Keep the requested lancet
view of the rock and Bell Tower in that review.
