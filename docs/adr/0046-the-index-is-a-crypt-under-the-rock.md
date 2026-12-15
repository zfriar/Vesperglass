# ADR 0046: The Drowned Index is a crypt under the rock

- **Status:** accepted (decided by the maintainer 2026-12-11; site anchors set and the descent built 2026-12-14)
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

## Site anchors (2026-12-14, spec 022 CHP-0)
The goal run settles the anchors in `levels/site_plan.gd`. The maintainer
gave the run the latitude to make this call; it can be changed at review.
- **The Heart is under the Keep.** The nave keeps its own frame and its
  six halls. `SitePlan.index_to_site_transform()` places it: the Heart's end
  wall at site (-98, -110), the nave on a bearing of about 225 degrees (to
  the south-west). The Heart starts at site (-74.1, -85.8), 8 m from under
  the Bell. The Bell Under the Keep (the finale) is then directly above the
  Index's Heart.
- **The West Seal is under the causeway's first span,** at site
  (21.5, 11.2). The names "west" and "east" in Level Three's node names
  are the nave's local axes; in the site, the West Seal is the nave's
  north-east end. No player sees these names.
- **The floor is at site -34.** The choir's crown (local 16.4 m) is then
  at site -17.6, 3.1 m under the Keep's foundations (site -14.5). The
  crypt's blackwater (local -2.1) is 22 m under the tide: the Index is
  drowned and sealed.
- **The descent:** from Level Two's exit (site 145.4, 4.6, 0) to the West
  Seal is 124.4 m of run and 38.6 m of drop (17 degrees). It goes down
  and back under the sea entrance and the causeway. That length crosses
  LD-9's 12 s limit, so the descent is built as play with its own
  decisions, in its own PR (CHP-0b). **Level Three opens on it.** Level
  Two ends "by a stair beneath the tide", and Level Three starts at the top
  of that stair, at the same site point as Level Two's exit (the seam).
  The descent cannot be Level Two's: Level Two's bot takes 92 s and Level
  Three's 98 s, and FUL-1 needs 5 s between them. The wardens' hold (ADR
  0034) then waits for her at the West Seal, not at the spawn: their
  rounds start at her first step past the threshold, so ADR 0039's 20 s
  still holds. The descent holds the lancet: near its top, above the tide,
  a window looks to the rock and the Bell Tower. It is the last sight of
  the sky, so Level Three draws the Keep (`KeepModel`), the sea and the
  sky through the site transform, as the Ward and Saltbreak do.
- A unit test (`_test_index_site_anchors`) holds these numbers: the Heart's
  four corners lie in the Keep's measured footprint, every crown is 2 m
  or more under the foundations, and the descent is 20 degrees or less.
- Known, not changed here: Saltbreak's sea is at local -7.2, and the site
  tide is -13.5. Saltbreak's frame has no Y offset, so its sea stands
  6.3 m over the site tide.

## Built (2026-12-14, spec 022 CHP-0b)
`levels/index_descent.gd` builds the descent in Level Three. The route and
the reasons for its shape:
- **The seam.** Level Three's spawn is Level Two's exit floor in the site
  (the reading hall's east bay, floor 3.8). A unit test holds it to 5 cm.
- **Octagonal chambers.** Slice blocks are boxes on the level's axes, and
  the sea entrance is 45 degrees off them. An octagon squared to the
  level's axes has its diagonal faces on the sea entrance's axes. The
  passages keep the building's line between diagonal faces, and each w
  puzzle is in a chamber, on the level's axes.
- **The Tide Chamber,** 1 m over Saltbreak's sea. The surge is the world's
  water, solid in the Sea Slice (w 0 to 1.8): she leaves the slice to
  pass. Its lancet looks on the Keep (about 23 degrees off its axis).
- **The Drowned Landing.** Its floor is the world's stone, solid only low
  in the Sea Slice (w 0.3 to 0.8), over a shaft. She goes back into the
  slice to cross it. Above the slice she falls and returns to the door's
  checkpoint (ADR 0031).
- **The Seal Chamber** and a door in the West Seal. She arrives in w 0.5 at
  the threshold, as the old spawn stood. The wardens hold until she is in
  (ADR 0034), and the Index's clocks (`dynamic_clock`, `index_gate_clock`)
  start there. The drift locks and stones meet her in their old phase; the
  bot's waits stay under LD-9's 12 s.
- **The sea.** The sea plane is cut where the stair goes under the
  waterline; the passage's roof and walls stand over the cut.
- Level Three now has the moon sky and the site's exterior (the Keep at
  true scale, the vista, the sea).
- The bot's Heart route had depended on the clock's phase: it jumped for
  a drifting stone from w 7.2, and the shift in the air took longer than
  the jump. It now shifts to w 4.0, a slice neither warden watches, first.
