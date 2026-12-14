# ADR 0044: Outer walls look like a sea fortress's

- **Status:** accepted (decided by the maintainer 2026-12-11; partly built 2026-12-13)
- **Date:** 2026-12-11
- **Specs:** 011, 019
- **Source:** the architecture review (findings 1, 3 to 7, question 2)

## Context
The walls are thin for a fortress. In the hub, 25 of 32 walls are 0.6 m
thick, the Bell Tower's walls included (to 17.4 m high). Saltbreak's
walls are 0.4 m. The Index has 0.4 to 0.45 m walls under an 11.65 m
pointed vault, with no buttresses. A door's reveal is only the wall's
thickness, so doors look like cut-outs and towers look like stage flats.
The review also found structure that does not reach the ground: the
foundations stop at y -9.0 above a tide at -13.5, the Ward's sea wall
floats about 9.5 m above the sea, and there is an 0.8 m void under the
hub's walls.

## Options considered
1. **Sea-fortress walls:** a visual outer skin and deep door reveals
   (1.5 to 2 m) on outer walls, and buttresses under the Index's ribs.
   Collision does not change.
2. **Keep the slim walls,** and fix only the voids under them.

## Decision
Option 1 (the maintainer's choice).
- Outer walls get a visual skin to 1.5 to 2 m. Doors in outer walls get
  reveals and lintels of that depth.
- The Index gets pilaster buttresses under each rib, landing on plinths.
- All structure goes down to the ground: foundations to the tide or the
  rock, footings under the Ward's sea wall and lamp-walk, and the missing
  Saltbreak footings and well-house posts.
- Collision walls do not change, so the routes and the bots do not change.

## Consequences
- The skin is visual only: it is part of the static dressing merge
  (PRO-7) and adds no collision. The cost is measured with `make profile`.
- Evidence when built: the review's support probe reports no structure
  more than 0.1 m above its support; before and after captures of
  doorways and exteriors; the traversal bots pass without change.
- Built first (2026-12-12): the Keep's plinths go below the tide
  (`HubBuilder.FOUNDATION_BOTTOM` -14.5, was -9.0), grow to carry the walls,
  and rise to 2 cm under the floor (the 0.8 m void under the walls is
  closed); the wing's walls too (`KeepBuildings.SEA_FOOT` -14.5, was -8.0).
  `tests/demo_smoke.gd` (mutation: the old depth fails);
  `shots/contact_63_keep_foundations.jpg`.
- Footings (2026-12-12): the Ward's sea wall and lamp-walk post go below
  the tide; Saltbreak's Loft yard and the two low outer stairs get footings,
  and the second sluice pillar and the two outer-stair arches' far piers do
  too (they had generated names, so the footing pass by name missed them).
  `tests/demo_smoke.gd` `_test_footings` (mutation: twin names fail);
  `shots/contact_64_footings.jpg`.
- The Index's pilasters (2026-12-12): under each rib's corbel, on both
  walls, a pilaster down to a plinth on the floor (`IndexNave._pilaster`;
  74 in the Index's six halls, and more in its sea entrance), in the ribs'
  trim stone. Visual
  only. They carry `Fittings.NOT_A_SURFACE`, so the cobweb probes do not
  hang webs from their tops. `tests/demo_smoke.gd` (one per rib line per
  wall; mutation: none fails); `shots/contact_76_index_pilasters.jpg`
  (subtle in the dark halls; a red debug frame confirmed the placement).
- The outer walls' skin (2026-12-12): 1.0 m of stone outside each owned
  outer wall of the Prologue (1.6 m in all), from `FOUNDATION_BOTTOM` up to
  the wall top, as 25 runs (`HubBuilder._skin_runs`, `SKIN_DEPTH`). A run
  stops at each doorway, so the stop is the door's reveal; a lintel spans a
  doorway where the skin stands on both sides. It keeps 0.6 m clear of any
  neighbouring room (the annex's eaves hung over the first version). The
  buttresses and lancets stand on the skin's face. Visual only, and the
  routes and the bots do not change. `tests/demo_smoke.gd`: each run reaches
  the sea, is `SKIN_DEPTH` thick, and holds no collision inside it (less its
  ends, where it abuts neighbours' walls, and the top 0.6 m, where eaves
  rest). Mutations: the skin stopping at y 0 fails; the old 0.15 m clearance
  fails (the annex roof). `shots/contact_77_outer_wall_skin.jpg`.
- The Ward's skin (2026-12-12): the skin moved into
  `HubBuilder.build_skin()`, which the Prologue's exterior and the Ward
  both call (the exterior stands its buttresses on the runs it returns).
  The Ward gets 13 runs and 2 lintels. `tests/demo_smoke.gd`
  (`_check_skin`, now for both chapters; mutation: the Ward without the
  call fails with 0 runs); `shots/contact_79_ward_wall_skin.jpg` (a deep
  reveal at a door off the square).
- The skin's cost (2026-12-12, `make profile`, reference machine): draw
  calls +5 in the Prologue (`chart_hall` 899 to 904) and +6 in the Ward
  (`ward_arrival` 825 to 831). Frame time: under the machine's noise. In
  interleaved runs (before, after, before, after) the control view that no
  change touched (`index_stacks`) moved from 7.8 to 10.3 ms of GPU time,
  and in the same round the skin's views changed by +0.4 ms (`chart_hall`,
  which also has the shelters of ATM-11k) and +0.7 ms (`ward_arrival`).
  The four views over the p95 budget (SHIP-10) were over it before the
  skin too.
- Still open: the skin on Saltbreak's buildings and the Index exterior
  (not `HubBuilder` rooms; each needs its own pass).
- Site elevation (2026-12-13): the Ward's sea level is the shared site datum.
  The Keep summit is 20 m higher, so its Prologue-local tide is -33.5 m and
  its foundation bottoms are -34.5 m (`HubBuilder.FOUNDATION_BOTTOM` and
  `KeepBuildings.SEA_FOOT`). The Prologue coastal vista is lowered 20 m;
  its site-level water and the Ward's water now both sit at -13.5 m.
