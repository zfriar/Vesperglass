# ADR 0043: The keep has one real site plan

- **Status:** accepted (decided by the maintainer 2026-12-11; implementation in progress 2026-12-13)
- **Date:** 2026-12-11
- **Specs:** 011, 019 (each level a place in the keep)
- **Source:** the architecture review (finding 2, question 1)

## Context
Each chapter is its own scene, and each fakes the others in its backdrop.
`main._build_keep_exterior` runs in Level One and Level Two too. These
chapters build the Prologue's undercroft arches, piers, tide towers and
seven Farshore islands at the same positions. Thus the Ward and the
causeway stand where the Keep stands, in the same ring of islands. The
far Keep on their skyline (`WardChapter._build_far_keep`, a body 34 m by
44 m and a spire of about 75 m) is about five times the size of the real
Keep, and it has a different silhouette.

## Options considered
1. **One real site plan.** One coordinate frame for the whole keep. Each
   chapter places the shared vista and a true-scale Keep through its own
   site transform.
2. **Staged backdrops, fixed.** Each chapter keeps its own backdrop. Stop
   the copy of the Prologue's islands, and rebuild the far Keep at true
   scale.

## Decision
Option 1 (the maintainer's choice). The site:
- **One rock:** a promontory with cliffs and a battered sea wall.
- **The Keep** is on the summit: the gallery, the Chart Hall and Bell
  Tower, the north wing to the Orrery on its own stack, and the treasury.
- **The Ward** is on the rock's lower, landward terrace, inside the same
  curtain wall. The Bell Tower is on its skyline at true scale and
  bearing. Its sea wall and lamp-walk go down to the tide. The lamp-walk
  ends at the causeway head.
- **The Saltbreak causeway** goes out from that head to a tidal islet.
  The Index's sea entrance is on the islet (ADR 0046).

The canonical X/Z origin is the Level One exit / Level Two arrival seam.
The vertical datum remains the Ward floor, so the causeway head's site Y is
not forced to zero. +X is east and +Z north; chapter orientations remain
subject to landmark verification.

## Consequences
- One table of site transforms (offset and turn per chapter) places the
  Farshore vista and a low-poly model of the real Keep in each chapter.
  The player's bearings stay true: from the causeway, the Keep and the
  Ward are to the west.
- Prologue-only pieces (arches, piers, tide towers) are built only in the
  Prologue.
- Connecting marks: the same tide towers at the causeway head in each
  chapter; the Bell Tower visible from each chapter, the Index included
  (through a lancet); the Prologue's sea gate looks out on the causeway.
- Evidence when built: exterior captures from each chapter, and a test
  that the far Keep's bounds match the real Keep's within 10%.

## Progress
- Built first (2026-12-12): the rock in the Prologue (`HubBuilder._build_rock`):
  three ragged tiers under each room, from below the tide up to
  `ROCK_TOP` -10.0, under the undercroft arcade. Visual only.
  `tests/demo_smoke.gd` (mutation: no rock fails);
  `shots/contact_65_keep_rock.jpg`.
- The true-scale far Keep (2026-12-12): `KeepModel` builds the Keep seen
  from another chapter from the real Keep's numbers (the Prologue's rooms,
  the Bell Tower, the annex, the Orrery chamber), with a belfry, the Bell,
  a spire, the rose and the Orrery's dome, on its rock. It replaces the old
  far Keep, which was about five times too big. The Keep's floor is 20 m
  above the Ward (`main.KEEP_SUMMIT`), and its Bell is 88 m off
  (`WARD_KEEP_BELL`): turned to face the Ward, its sea-gate wing is 31.6 m
  nearer than the Bell, so at 70 m it filled the view; at 110 m the spire
  fell under the square's south wall (L1-7). The causeway sees
  the same model. `tests/demo_smoke.gd` (the measured spans within 10% of
  the real footprint; mutation: five times the scale fails);
  `shots/contact_74_true_scale_keep.jpg`. Still to build: one table of
  site transforms for every chapter (the two skylines place the model by
  hand), and the Ward's terrace.
- Prologue-only pieces (2026-12-12): only the Prologue builds the undercroft
  arcade (14 piers, 12 pointed arches); the Ward and the causeway stood in
  a copy of it. The tide towers stay in every chapter (the connecting
  mark). A Saltbreak detail check counted the copied arches (250 joints);
  it now counts Saltbreak's own (196, at least 190). `tests/demo_smoke.gd`
  (mutation: the arcade in every chapter fails);
  `shots/contact_75_prologue_only_arcade.jpg` (no visible change: the copy
  was under the chapters' floors). At that point, the Farshore islands
  still shared Prologue-local positions. They now follow provisional chapter
  transforms, but their final site coordinates remain open.
- A bearing finding (2026-12-12, measured before the decision): the two skylines
  agree on the Keep's distance but not on its bearing. In the Ward's frame
  the lamp-walk ends at x 52 (`main.LAMP_WALK_END_X`) and the Keep's Bell
  is at (4, -88) (`WARD_KEEP_BELL`): from the causeway head the Keep is
  100 m off, 61 degrees south of west. On the causeway, the skyline frame
  (`WardChapter._build_saltbreak_skyline`) puts the Ward's sea wall 34 m
  west, so the true Keep would be at about (-82, -88): 120 m, 47 degrees
  south of west. It is built at (-120, 0): 120 m, due west, behind the
  Ward's roofs, where the look-back view (`saltbreak_look_back`) frames
  it. Options for the maintainer:
  1. Move the causeway's Keep to its true bearing (the site table's
     result), and turn the look-back view or let the player find it to the
     south-west.
  2. Move the Ward's Keep west of the lamp-walk, so both agree on "west".
     The Ward's sightlines (L1-7, from the spawn and the square) limit
     where it can go.
  3. Keep the 47-degree liberty for the composition, and name it in the
     site table as a known exception.
  Recommended: 1. It is what "the player's bearings stay true" asks for,
  and the Keep stays in a wide look back. This was the open question; the
  maintainer's decision is recorded below.
- **Bearing decision (2026-12-13, maintainer):** option 1. The Saltbreak
  skyline places the Keep's Bell at `(-82, -88)` from the causeway head,
  about 120 m away and 47 degrees south of west. Its look-back composition
  must not move that landmark back due west. The site-frame implementation
  is in progress; this decision does not by itself resolve the remaining
  chapter transforms or the Farshore island table.
- **Vertical datum decision (2026-12-13, maintainer):** the Ward's local
  floor and tide define the site elevation frame; the Keep summit remains
  20 m above the Ward. The Prologue's sea and coastal vista are lowered by
  20 m in its local frame so they meet the Ward's site-level tide.
- **Initial frame extraction (2026-12-13, in progress):** `levels/site_plan.gd`
  now centralizes the current Prologue, Ward, and Saltbreak reference
  transforms. The Prologue Keep Bell at `(22.5, 19.4, 0)` maps to site
  `(-82, 39.4, -88)`, yielding translation `(-104.5, 20, -88)`. The Ward
  exit now sits at the lower landing `(75.5, 0, 0)` of a 15-step stair
  descending from the Lamp-walk post deck at y=3.0 over a 5.5 m run. Its
  landing and the Saltbreak departure pier deck at y=0.0 share the site X/Z
  origin and elevation; Saltbreak arrives at local `(1, 0.02, 0)`. This
  replaces the earlier 3.78 m estimate, which compared Saltbreak's spawn to
  the Ward exit trigger y=3.8 rather than to its supported deck. The Ward Bell
  is placed at local `(-7.5, 39.4, -88)`, which maps to the accepted
  `(-82, 39.4, -88)` site landmark. The Ward's x=52 lamp-walk end maps to
  site x=-23.5. Saltbreak maps with translation `(-1, 0, 0)`. The shared coast
  vista follows these transforms; the Prologue and Ward sea planes resolve to
  site y=-13.5, and Saltbreak remains at its -7.2 high-water scene level.
- **Still open:** the Farshore island/tide-tower site coordinates and the
  relation between Level Two's sea entrance and Level Three's crypt. See
  ADR 0046: the sea entrance is about 94 m east of the causeway head, but no
  separate islet terrain is defined there; the Index nave is a separate
  x=-0.4–170.2 frame, and its descent back under the Keep's rock is not built.

