# 022 The rest of the chapters (goal run, 2026-12-14)

**Ask (maintainer, 2026-12-14):** "Set a goal to build the rest of the
chapters, keeping the architecture fixes in main."

**Goal:** the arc that [spec 015](015-the-arc.md) decided (ADR 0024) is
playable from the title to the credits. Chapters 4 to 6 and the finale are
built after Level Three, and the bots finish the whole campaign. This is
SHIP-11 of [spec 020](020-a-game-you-can-ship.md). The run does not finish
in one night. It goes one small, playable increment at a time, and HANDOFF
records what is left after each one.

"Keeping the architecture fixes in main" has two parts. This spec holds both:

1. **Every increment lands on `main`.** Each step is one branch from
   `origin/main` and one squash-merged PR. No long-lived chapter branch. After
   each merge, `main` is green and every chapter is playable.
2. **The architecture review's rules are gates from the first day** of each
   new chapter. They are not a retrofit pass at the end. The rules are in
   ADRs 0037, 0043 to 0046, 0050 and 0051, and in spec 019 (PLC rows); CHP-13 lists them.

## What is there now (2026-12-14)

- Playable: the Prologue and Levels One to Three. The bots play all four.
- `main.gd` is 5,883 lines. Each chapter's build is in `levels/<chapter>.gd`
  (spec 021, ADR 0037). The site plan is `levels/site_plan.gd` (ADR 0043).
- Not built: the Chart's plates, the interludes, the strongroom, the Shadow
  Projector, the 4D Grapnel, tiers 2 and 3 as chapter enemies, chapters 4 to 6,
  the blitz, the three minds and the three endings.
- Open architecture item: the Index's site connection (HANDOFF, architecture
  review item 5). Chapter 4 sits under the sea stack, so it needs the site
  table settled first (CHP-0).

## Requirements

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| CHP-0 | **The site table is settled before a new chapter is placed.** The Index's sea door and the tide-isle share one site frame with the causeway, and a roofed stone stair with a tide-washed, walkable section joins the sea entrance to the West Seal (ADR 0046). Level Three's nave has a site transform. | `site_plan.gd` unit test (every chapter has a transform; seams meet within 0.05 m); Level Three bot run; capture | verified (2026-12-14): **CHP-0a, the anchors** (#169): `SitePlan.index_to_site_transform()` puts the Heart under the Keep, the West Seal under the causeway, the floor at site -34 (`_test_index_site_anchors`). **CHP-0b, the stair beneath the tide**: Level Three opens at Level Two's exit (`_test_index_descent_seam`: the same site point and floor, each stretch 25 degrees or less, the lancet within 30 degrees of the Bell; mutation-checked) and walks down through three octagonal chambers to the West Seal (`levels/index_descent.gd`). The surge stops her in the Sea Slice; above it the Drowned Landing is a ghost, and she falls back to its door (`_test_index_descent_rules`). The whole-chapter bot: 119 s (was 98), 54 decisions, longest gap 9.4 s; PLC-1 0 of 223 places open; TRV-10 0 contacts. Captures: `index_stair_head`, `index_tide_chamber`, `index_lancet_keep`, `index_drowned_landing`. |
| CHP-1 | **The Chart lights.** Plate state is saved across the campaign. Blue (E) lights when the Heart is taken, teal (D) after the beacon, gold (F) after the Index, oxblood (A) after the Curator's Stair. | unit test: the lit plates at each stage; SHIP-1b fingerprint test | verified (2026-12-14): `SaveGame.PLATES` and `lit_plates()`: a plate lights when its chapter is won (`main._save_progress`) and is kept by every later save (checkpoints, chapters, replays); an older save lights the plates of the chapters she has finished. The hub's Chart draws lit plates as glowing glass and dark ones as cold glass. `_test_chart_plates` (unit: the plates at each stage; a checkpoint after F keeps it, the SHIP-1b rewrite) and `_test_chart_plates_lit` (smoke: the hub after the Index shows E, D, F lit, A dark); mutation-checked (no plates in `_write`; the notes reordered; the hub ignoring the save). Capture `hub_chart_plates`. |
| CHP-2 | **The strongroom's first slice** (decided: before chapters 4 to 6). Two tesseract cells, the master rotor, two tumblers and one stick of chalk. The cell adjacency is a true tesseract (8 cells, 6 neighbors each, 24 square faces between them) and xw-then-zw docks a different cell than zw-then-xw. | property tests; bot runs of the wrong order (fails safely) and the right order | verified (2026-12-14), as a trial (ADR 0052), design R1: `TesseractLock` (8 cells; xw and zw quarter turns through `Rotor.quarter`; each cell's face toward a neighbor faces that neighbor's place) and `strongroom.tscn` (`StrongroomTrial`). Property tests, 2000 cases each: the cells stay a tesseract (8 places, 6 neighbors each, 24 faces); xw-then-zw and zw-then-xw always differ; four turns in a plane undo themselves; zw never changes the door's cell and xw docks the cell from -w; every state is within 5 turns of rest; orientation follows the places (mutation-checked). `_test_strongroom_goal` (unit): 24 states; the ward faces her in one (Z K K); the vault with the gold cell at the door in one; 7 turns in all; the bead's two throws. `_test_strongroom_trial` (bot): the decoys Z Z and K Z fail safely; Z K K slides the ward pin out; unchalked it slides back; a bead from the wrong slice stands the pin past the mark; with the ward chalked and the bead from the other side, the vault opens under her; the trial writes no save; after 300 random turns the vault is still shut and the reasoned answer opens it (mutation-checked: the ward without its face check; the bead pin without a bead). Legibility after the maintainer's playtest (2026-12-15): the plate's Z and K rings (unit-tested against the turns), muted cells, the live bead gauge and its 3-4-5 plaque, a state line. The reveal: the coffer opens on Marenne's tag and the Bell's tongue, a 4D ball that tolls when she shifts into its slice (bot-checked). Second playtest: the tesseract figure (its turn animation unit-tested against the lock), the wheel's brake (F), a ghost bead and pin with no numbers, the ward bolt, frames in the cell's color. Architecture: each room a cube of the lock (brass edges, ribbed ceiling, cogs that turn with the lock), the Keep's masonry and sparse decay. Third playtest (solved): the figure marks her place and the door's arm, no plaque; on the oxblood floor the notice names the pin the vault waits for; the ghost pin stays while the bead is held and the ring lights at the mark. **In the campaign** (2026-12-16, ADR 0053): an interlude after the Index (the Index's win leads to it; it saves; its win leads to the credits); the way in is the crown, a stair from a Keep door and a hatch that shuts above her (bot-walked; the shut hatch is solid); six faces per room (grates and hatches in the tint of the cell beyond); tesserae inlays, a turning wheel, a framed plate, a reliquary coffer, salt and damp. Captures `strongroom_figure`, `strongroom_figure_gold`, `strongroom_room`, `strongroom_door`, `strongroom_rotor`, `strongroom_plate`, `strongroom_keyway`, `strongroom_reveal`, `strongroom_home_behind_door`, `strongroom_ward_faces`, `strongroom_vault`, `strongroom_approach`, `strongroom_crown`, `strongroom_hatch_shut`. |
| CHP-3 | **The first interlude** (after Level Two). The Chart Hall's teal plate lights, the Lamplighter stays awake, one new door opens toward the Index stair. The interlude changes one room only. | bot route; capture | proposed |
| CHP-4 | **The Shadow Projector** (GAD-8, first half). Its spec row in 013, its safe room where it is the only answer (LD-6, FUL-6 drill), its wrong use, and a property test that the shadow is the exact projection of the 4D key. | GAD-2/GAD-3 per tool; property test | proposed |
| CHP-5 | **Chapter 4, the Lantern Works:** a lantern foundry under the sea stack. Belief Lamplighters (tier 2: a particle filter over x, z, w fed by the hum; PRO-5, ADR 0008) in numbers. Beat: her child-sized coat, tagged in Marenne's hand. Three acts (spec 018). | whole-chapter bot run; traversal per puzzle, mutation-checked; captures | proposed |
| CHP-6 | **The 4D Grapnel** (GAD-8, second half), salvaged from Marenne's line. Spec row, safe room, drill, wrong use. | as CHP-4 | proposed |
| CHP-7 | **Chapter 5, Marenne's Wreck:** her survey ship stranded across the waters. Her crew (tier 0, many eyes); the hull shifts in w. No new tool: it combines every tool (an exam). Beat: her logs prove Alis's past. Where the Wreck lies and which plate it lights are open (015): the run proposes both in an ADR and builds the proposal. | as CHP-5; proposed ADR | proposed |
| CHP-8 | **Chapter 6, the Curator's Stair:** an inverted tower whose floors exist one water at a time. The Curator (tier 3: every water except the Sea Slice; sees one slice at a time). Marenne's crew wait in the Sea Slice. Beat: Marenne unmasks; the Curator explains the Bell. The oxblood plate lights. | as CHP-5 | proposed |
| CHP-9 | **The finale's lock:** the full Tesseract Strongroom. Eight cells, four tumblers (D Rotor, F Lure, A Projector, E Alis), chalk holds pins, the Anchor follows its mark's w, the crew's patrol is a turn she can borrow. No hints. A lock-state plate in the world, a checkpoint per tumbler, and no wrong answer kills. | property tests; bot per tumbler, wrong order and right order | proposed |
| CHP-10 | **The blitz:** the Keep folds, one water every ~25 s, along the Prologue hub run backwards. One variant per ending. A checkpoint per collapse; the time allowed is the bot's time plus 40%. | bot run per variant; LD-9 gap limit | proposed |
| CHP-11 | **The three minds, outthought, not fought** (no weapons, game-wide): the Lamplighter (hearing), Marenne (planning over the slice graph; a false plan fools her), the Curator (a 4D peer; the Sea Slice stalemate). | unit tests of each mind; bot beats each by the intended rule, and loses to the obvious move | proposed |
| CHP-12 | **Three endings**, each a blitz variant with its own epilogue: ring the Bell, keep it broken, use the routes. The third's shape is open (015): the run builds the draft and records it in an ADR. The arc's ending replaces Level Three's in the credits (SHIP-6). | bot reaches each epilogue; credits boot | proposed |
| CHP-13 | **The architecture gates, for every new chapter, from its first PR:** one site frame (ADR 0043; a transform in `site_plan.gd`, no new local frame without a measured seam); sea-fortress walls with the skin and reveals (ADR 0044); slice platforms show supports in their band (ADR 0045); a solid roof wherever she stands, unless in `OPEN_AIR` (PLC-1), and springing lines clear of jumps (PLC-2); visual stair treads at `HubBuilder.VISUAL_RISE` (0.2 m); links go somewhere (PLC-8); no blind exteriors (PLC-9); gates in oxblood and brass (PLC-4); the light cap of 48 and `tools/light_audit.gd --strict` (in `make test`) (ADR 0051); the camera never passes through a drawn surface (TRV-10); footings under anything that stands on the sea. | the existing checks, run on the new chapter in `make ci`; contact sheet | proposed |
| CHP-14 | **`main` stays whole.** Each increment is one PR from `origin/main`; `make ci` is green before it merges; every chapter, old and new, boots from the chapter select and its bot run passes after each merge. | CI; `make release-check` | proposed |
| CHP-15 | **The split holds** (ADR 0037, SPL-7). New chapters are builders in `levels/<chapter>.gd`; new tools go in `gadgets.gd`; new minds go in their own files. `main.gd` does not grow past 5,883 lines; a check in `make test` fails if it does. | line-count check | proposed |
| CHP-16 | **The challenge rises** (LD-11, LD-12, FUL-1): each chapter's bot time is at least 5 s over the one before; each puzzle combines more ideas than the last chapter's; the full map is hidden; each chapter's obvious route is barred in the Sea Slice (the world's slice, spec 014). | FUL-1 test extended; per-chapter puzzle table in this spec | proposed |
| CHP-17 | **The record.** An ADR for each decision (proposed when the maintainer must choose), a devlog entry for each chapter, a guide for each new tool and mind, the docs in ASD-STE100 and American spelling. HANDOFF is current after each PR, and its playtest questions list grows rather than blocking the run. | `make docs`; HANDOFF | proposed |

## Order

One PR for each step. Each step leaves the game playable. When a step is
too large for one PR, split it by act.

0. **CHP-0** the Index's site connection (finishes architecture item 5).
1. **CHP-1** the Chart lights (S).
2. **CHP-2** the strongroom's two cells (M). Then a pause point: the arc
   bends if the lock is not fun. The maintainer playtests at the end, so the
   run does not wait. It records the feel question in HANDOFF and goes on.
3. **CHP-3** the first interlude (M).
4. **CHP-4** the Shadow Projector, then **CHP-5** the Lantern Works by act.
5. **CHP-6** the Grapnel, then **CHP-7** the Wreck by act, then **CHP-8**
   the Curator's Stair by act. The interludes after each act go with them.
6. **CHP-9** the full lock, **CHP-10** the blitz, **CHP-11** the minds,
   **CHP-12** the endings.

CHP-13 to CHP-17 apply to every step.

## Out of scope

- Outside playtests (SHIP-9). They wait until the arc is built.
- Performance work past the light cap. Feel first; speed comes at the end
  (spec 007, SHIP-10).
- Moving state out of `main.gd` (ADR 0037).
- Decisions that are the maintainer's: proposed ADRs 0029, 0030, 0032,
  0033, 0047, 0048 and 0049 stay open. The run does not build on a guess
  about them.
