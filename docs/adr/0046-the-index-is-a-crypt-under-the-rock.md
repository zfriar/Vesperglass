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
