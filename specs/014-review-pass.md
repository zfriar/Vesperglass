# 014 Review pass: the world's slice, the job, the look

**Ask (maintainer, 2026-12-05):** after a walkthrough, four reviewers played
the game through different lenses (art director, level designer, first-time
player, narrative designer). Their findings, merged and ranked, are below; the
maintainer asked to "prioritize and address all of them". The long-run arc is
in [015](015-the-arc.md).

## The world's slice

The maintainer's rule: "be exact about what is the W that the world sees and
what is unique to Alis", and "normal W should be more or less the unbeatable
path that no other thief could get through". Enemies live there; later ones
may reach further.

- **The world lives at `W_WORLD = 0.5`,** the slice every chapter starts and
  resets in. A body there touches w 0.15 to 0.85 (Alis's half-width is 0.35).
- **A thief barrier** is solid over at least w 0 to 1.3 (the roof hatch's band)
  and stops a standing or running jump (apex 2.27 m, about 6.8 m of gap).
- **What only Alis uses** lives at w 1.65 or above.
- **Enemies** see the world's slice unless the chapter says otherwise.

## Requirements

Ranked: tier 1 first. Each row is closed by its evidence.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| **Tier 1: the world's slice** | | | |
| WS-1 | `W_WORLD` is a constant; spawn, reset and story checks use it | grep: no literal 0.5 spawn slice left in `main.gd` | verified: `W_WORLD`, `WORLD_BARRIER_W_TOP`, `ALIS_W_FLOOR` in `main.gd`; spawn, reset and the roof story check use it |
| WS-2 | A bot that never shifts cannot pass a thief barrier in any chapter | `_test_world_slice_is_shut` (traversal), fails on each leak below | verified: `tests/world_reach.gd` floods every floor a thief can walk or jump to (the real jump arc, rays for walls) in one slice; the test floods each chapter from its spawn, and the hub from the gallery floor and the window walk, and fails past each first barrier. Fails with the 3.6 m partition (window walk onto its top) and with the old low step (Level One archive) |
| WS-3 | Hub calibration is mandatory: the partition can't be vaulted from the window walk, the high slices have no floor past it, and the landing is the only way to the Chart Hall door | WS-2; the critical-path bot still passes | verified: the partition is full height (8.5 m); in the slices where it is open the floor ends at x 4 over the glaziers' pit (an undertide that returns her to the gallery floor); stair B is 0.5 m higher (past a jump from any floor); the window walk east of its stair head is a low-slice structure; the gallery-hall door is warded until calibration. `_test_world_slice_is_shut` floods the gallery holding each slice 3.1 to 7.6 and fails if anything past the partition is reached (fails without the pit, with stair B at 2.1, or with the walk solid in every slice). The bot now crosses back over the partition with a shift in the air. `shots/contact_38_world_slice_calibration.jpg` |
| WS-4 | Level One: no jump from the low index step to the archive | WS-2; `_test_level_one_whole` | verified: the low step moved 1.2 m west (7.8 m short of the archive). The baffle's side channel stays: `demo_smoke.gd` keeps it as a deliberate second answer ("reward shifting slices or using its narrow side channel"); a decision for the maintainer (HANDOFF) |
| WS-5 | Level Two: Fold Chalk is the only way past the portcullis | a bot without chalk fails; `_test_level_two_whole` | proposed |
| WS-6 | The Lamplighter starts in the world's slice and retunes only after it hears a shift; Levels One and Two get a world-slice guard each | warden unit test; traversal | proposed |
| **Tier 2: the job, never the where** | | | |
| JOB-1 | A job dossier (Tab): the job, a ledger of found/missing, wards, satchel, margins, last word; opens at each chapter start in place of the timed briefing; never shows places, w values or solutions | smoke test; capture `dossier_*` | proposed |
| JOB-2 | The HUD is honest: Orrery records counted, EXIT only open when it is, the roof objective doesn't name unseen rooms | smoke test | proposed |
| JOB-3 | Restart is confirmed (press R twice); every reset says what was kept and lost | smoke test | proposed |
| JOB-4 | No notice says where: no "toward w=7", no exact shift amount after the Prologue; the field log keeps the brief pinned and drops tool echoes; one name per thing (chapter, survey table, field chart) | grep test over notice strings | proposed |
| **Tier 3: the look** | | | |
| ART-1 | Stained glass in a deep jewel palette with tracery, at lower emission, in deep reveals | before/after sheet | proposed |
| ART-2 | One shared pointed arch replaces every pentagon gable | before/after sheet | proposed |
| ART-3 | Interiors are roofed: ribbed vaults, barrel vaults in the tide engine and Index, a belfry roof | before/after sheet | proposed |
| ART-4 | Hero props rebuilt: the wardens, the survey table, the Bell, the Heart, the orrery | before/after sheet; smoke still finds them | proposed |
| ART-5 | Grit: the tide engine's gears mesh on axles with pipes and gauges; the sea gate has a portcullis and water stair; no neon pink or cyan; textured exterior rock | before/after sheet | proposed |
| **Tier 4: flow and story** | | | |
| FLOW-1 | The hub's escape is a 4D crossing under pursuit | traversal bot | proposed |
| FLOW-2 | Level Three: a warden that follows slices covers the unwatched bands; each bay has a landmark | traversal bot; capture | proposed |
| FLOW-3 | Story consistency: one way to the Index, an ending for Level Three, the Bell's stakes said | text review | proposed |
