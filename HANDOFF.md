# Handoff

Where the project stands, what is next, and what needs a human. This file
holds the current state only: the history lives in `git log`, the
[ADRs](docs/adr/README.md) and the devlog (`docs/devlog/`).

**Status (2026-12-03).** The Prologue is the hub, from the roof arrival to the
sea gate, and a bot plays it end to end. The game is desktop-only
([ADR 0015](docs/adr/0015-desktop-only.md)); the docs site deploys from
`main`. Specs PRO-1..6 and PRO-8 are verified. PRO-7 (60 fps every
frame) is still partial after the candle clusters ([ADR 0010](docs/adr/0010-candle-clusters.md)).
The repository is hardened: reviewed, checked squash merges and pinned
actions ([ADR 0009](docs/adr/0009-feature-branches-and-local-gates.md)).
**The weak point is the look.** The maintainer finds it cartoony and
repetitive, and no stranger has played it yet.

## Goal for the next milestone (M6: atmosphere and proof)

> Three uncoached players finish the **desktop** Prologue in 8-15 minutes and
> none of them calls it cartoony in their written notes (`specs/playtests/`, to
> be created).
> Every hub viewpoint passes the strict image stats plus new stone-repetition
> and stone-value checks. Native p95 is at or under 16.7 ms.

## Next, in priority order

Each step goes through the spec loop (spec row, change, evidence, record) on
its own branch and squash-merged PR.

**M6 progress:** spec 011 measures the look against the mood board.
Merged so far:
- slate stone with proud blocks and a light grade (#7);
- the stone shader, which varies every block in every copy of the tile
  ([ADR 0011](docs/adr/0011-stone-shader-per-block-variation.md)). On the
  probes, the worst pair of neighbouring tiles' block surfaces is 0.71 (it was 1.00).
- flagstone floors and a stone look per level: the Keep, the Ward, the
  Saltbreak and the Drowned Index
  ([ADR 0012](docs/adr/0012-level-stone-kits.md)).
- ornate chandeliers and candelabra built from a lathe and a sweep
  ([ADR 0013](docs/adr/0013-procedural-ornate-fittings.md)).
- gloved first-person hands in a coat sleeve, with the Seamfinder on the left
  wrist and a leather PBR set
  ([ADR 0014](docs/adr/0014-procedural-gloved-hands.md)).
- the renderer spike: Compatibility is kept
  ([ADR 0016](docs/adr/0016-renderer-spike-keep-compatibility.md)). Forward+
  misses the 16.7 ms p95 budget on the reference iGPU (13-24 ms bare, 20-33 ms
  with SSAO, SSIL and volumetric fog). The spike also found slate slice blocks
  glowing as if they were slice feedback; with only phase and vault colours
  glowing now (REN-6), both renderers draw the same frame.
- wall relief in dressed limestone on every built hub wall (ATM-13, partial).
  No bare run is over 6 m, it works round existing dressing, and rooms side by
  side now share one wall (a doorway test guards every door).

ATM-1, 3 and 4 are partial: they need key lights and roofs, not grading.

The maintainer's direction (2026-12-03): keep doing art passes until the game
matches the mood board and its feel, detail first, desktop only. After the
relief PR, though, the story and level-design pass comes first (spec 012).

0. **Story and level pass** (spec 012, in progress). Done: the radio follows
   the hub (STO-1..3). The opening says why it is Alis, the beats fire by room
   in the hub's order, and the way out follows the Orrery. The entrance is
   shown (STO-4): the client's line, the skiff offshore, the barred stair door.
   Tightening is measured (LD-9): the bot plays the hub in 55 s with no gap
   over 4.3 s between decisions, and a gate keeps it that way. The walk has no
   dead stretches; the Prologue is short because every puzzle falls to its
   first idea. The vault is now a real puzzle (LD-10): the treasury curtain,
   crossed by jumping under its drifting band and shifting up in the air.
   The protagonist is Alis Coxwell ([ADR 0017](docs/adr/0017-protagonist-alis-coxwell.md)).
   Next:
    - LD-10 for the Orrery Wing and the Bell;
    - LD-11 (each chapter harder) and LD-12 (the full map is earned, and the
      field chart redrawn to belong to the world);
    - the gadgets ([spec 013](specs/013-gadgets.md), approved): one tool
      earned per chapter. GAD-1 is done: the Prologue gives only the Prism,
      Level One adds the Echo Spool, Level Two the Phase Anchor, now with a
      recall (GAD-4: X, three a chapter). Level Two's beacon now needs the
      wick from the Sluice Cistern, which only the recall climbs out of
      (GAD-3). Level One's last crossing is the Unwritten Approach, the Echo
      Spool's puzzle: spool the slice where step and exit meet, then jump at
      its amber ghost, not at the solid decoy. Level Two also earns Fold
      Chalk (GAD-5: V, two sticks): its beacon now stands in a walled
      gallery across a chasm, whose only causeway exists where a portcullis
      bars the door. The gallery is a blockout for the art round. Level Three earns the
      Hypersphere Lure (GAD-6: B, two): a 4D bead whose section reaches
      wardens across a band of slices while it sinks through w. Its room is
      the Index's last bay, where a phase screen opens only in the band a
      sluice warden watches; thrown from below the band it sinks away. No
      bot played Level Three before this one. Fold Chalk moved from the
      start of Level Two to a case on the beacon deck, after that chapter's
      other puzzles (a side review found chalk could flatten the helix and
      the cistern's lip). Open risk: in Level Three chalk is carried from
      the start, and a chalked phase baffle is solid in every slice, so it
      can block an Index warden's sight line. That may be a fair combined
      use or a skip; decide when Level Three is reworked (LD-11). Level Three also earns the
      Rotor Gauntlet (GAD-7: Z turns xw, K turns zw, at a cradle): the
      fold's key hangs in a 4D cradle past the Lure bay, and only Z then K
      sets it down where Alis can reach it. The beacon gallery now ends
      in the beacon stair (chalk's wrong use, GAD-3): the fold is on a
      plinth only its slices have, and of two sliding stairs the one that
      starts on the stair spot ends in the fold's niche. Every tool in the
      set now has a room and a wrong use. LD-12: after the Prologue the
      full chart is earned (a ledge in low slices, the cistern, a dead-end
      bay corner), and the field chart is redrawn as a surveyor's chart in
      a brass case. A reset (spotted, fallen,
      R) now refills every tool's charges and lifts all chalk, as it already
      restarted the job's pickups: a side review found two wasted Lures
      could leave Level Three unwinnable. LD-11 (partial): Level Two's
      undertide was a free all-w way under the helix; it is now a tide walk
      (midair shifts between alternating bands while following the tide).
      Spec 012 has a per-chapter difficulty table. Level Two's three-idea room is
      the tide sluice: the gangway rides the lip's tide, so the Anchor's
      recall holds only on the right tide, read with the Spool. The map
      station glyph no longer draws through stone (it gave the hidden
      cistern station away). The hands now move (ATM-14):
      shoulder pivots, breathing, a walking counter-swing, look lag, jump
      and landing, the lens raised while shifting, and a gesture per tool.
      Whole-chapter bot runs now cover Levels One to Three (spec 012
      LD-11 table). They found Level Three's maze was walked in one slice no
      warden sees; its gaps now open only in their warden's slice (timing,
      the Seam Echo, the Lure), and patrolling wardens no longer freeze at
      their first turn. LD-10 is done: the Bell (the ringer's corbel) and the
      Orrery Wing (span two on the tide). The loose ends are tied: chalk sticks
      and Lures on the wrist lens, the archive key on the objective HUD
      (its exit had read OPEN without it), and chalk against warden sight
      (allowed: in the Index it can only hide her by closing her way).
      The list is done; what is left is the playtest (questions below).

    Playtest questions, batched for the maintainer's playthrough at the end:
    the Lure bay's sink timing; whether the rotor plaque can be reasoned out;
    whether hidden chart stations feel found or chored; the Saltbreak Span
    and tide walk shift feel; whether the tide sluice's spool cue is
    readable; whether the hands' motion feels alive or busy; whether a sighting in the Index restarting the whole chapter is too harsh now the gaps force Alis into each warden's slice; whether the Bell's corbel reads as the way to the seal, and whether the mid-air shift there is too tight; whether span two's tide is readable (its tag changes with the tide; the faint grind) or just feels unfair; and anywhere "hard" became "unfair". Level Two's undertide walks still reach the
      beacon in every slice: the chapter needs more of this (LD-11).
   Risks from LD-10:
    - shift and drift guards now test where Alis will be this frame as well
      as where she is (TRV-6). In every level, a shift made while running at
      a block is refused about 0.12 m sooner. Play a shift-while-running
      stretch (the Saltbreak Span) to check the feel;
    - the warden moves without physics and can walk through the curtain;
    - the Heart's plinth and the far candelabrum float over the undertide in
      the low slices; the curtain's crimson is a first pass.

1. **Roofs and vaults** (M, next). Wall relief has landed (ATM-13): every
   built hub wall has plinths, a cornice, door frames, pilasters at most
   4.8 m apart and string courses, in dressed limestone. It costs +0.3-0.4 ms,
   close to ATM-6's limit, so further dressing must be cheap. Still to do:
    - rib vaults over the hall and the tide engine;
    - a roof, or a stated reason for its sky, in every room;
    - deep door reveals, not just frames;
    - flagstones outside.

   Judge it under Compatibility (ADR 0016).
2. **The feature mosaic** (S). Per-level kits and flagstone floors landed
   (ATM-11, ADR 0012). The mosaic now appears only in the Chart Hall, the vault and
   the Ward's archive, but up close it still reads as a fine pixel grid. Give
   it larger tesserae, uneven grout and a compass-rose design for the hall.
3. **Sconces, lanterns and soot** (S). The chandeliers and candelabra are
   ornate now (ATM-10). Give the wall candles and lanterns the same lathe and
   sweep treatment, and add soot above each flame on the stone (rather than
   the even streaks across the walls).
4. **First-person hands** (S, ATM-12): rebuilt (ADR 0014), and partial. Next,
   an asymmetric pose: the left hand raising the Seamfinder, the right holding
   a tool, through `Hands.arm`. Creases that follow the knuckles and wrist.
   Then the maintainer's eye: if they still read "off", say which part.
5. **Art review against the board.** After each of 1-4, a contact sheet of
   every hub viewpoint beside the board, and the maintainer's verdict. Repeat
   passes until both say it matches.
6. **Calibration jump** (S-M, decided). Slice stairs A (`w` 0-2.7) and B
   (3.3-5.7) share no `w` at all (`main.gd` `_build_calibration_gallery`), which
   breaks TRV-4's ≥0.4 overlap. Widen the overlap so the first jump needs no
   shift. Then teach the mid-air shift in a safe beat (a fall under 1 m) before
   the Bell steps, with a bot route proof for each.
7. **Retire the corridor fixture** (M). 10 of LOOK-1's 13 shots and many
   smoke checks still use `tests/fixtures/prologue_corridor.tscn`.
   Port the shots, then the checks, then delete `prologue_layout`, the corridor
   branch of `_build_level`, `_add_vault` and the unused `_dress_keep` parts.
8. **Spec and ADR for splitting `main.gd`** (L, after 7). Move it in this
   order:
    - (a) the prop kit (candelabra, arches, windows) into `levels/props.gd`;
    - (b) the three hub rooms still built by hand (gallery, annex, Orrery),
      which ADR 0006 says should come from the table;
    - (c) the HUD into `hud.gd`;
    - (d) levels 1-3 last.

   Hold the bot route time to ±1 s and the per-viewpoint pixel diffs under a
   threshold, and get `main.gd` under 3,000 lines.
9. **Uncoached playtests** (S each, repeated after 1-4). Create
   `specs/playtests/` and run three. Then tune the Orrery (TRV-9) and the
   warden (band 0.6, retune 0.45 w/s, hearing 7/11 m are guesses), and add one
   route proof with the warden **on**.
10. **Keep the learning track in step** (S-M):
    - Add a lesson on drift and shear (the Orrery depends on them, and they
      have neither a lesson nor a row in `the-maths.md`).
    - Add golden-value tests that feed the same inputs to Catch2 and the
      GDScript property tests.
    - Enforce CPP-1's "no warnings" with `-Werror` in CI.
    - Fix "seven lessons" to nine in `prototype/cpp-console/LEARNING.md`.

## Decisions needed

0. **The entrance** (spec 012, built as STO-4): the Keep is barred to anyone
   who walks in three dimensions, so the client's skiff and line put Alis on
   the clerestory roof, and the tide-glass pane is her way in. She shifts and
   falls into the gallery. The line, the skiff and the barred stair door are
   in `_dress_entrance` (`levels/hub_builder.gd`): veto or change it there.

1. **Minimum GPU:** the spike kept Compatibility because the reference
   machine is an iGPU (ADR 0016). If the minimum spec becomes a discrete GPU,
   Forward+ already draws a matching frame; say so and it can be reopened.
2. **Orrery difficulty** (TRV-9): the bot needs 27 s, so a careful player
   might take 3-6 minutes. Accept it, add a third tide crossing, or narrow the
   overlap window? Needs a playtest.
3. **Level 3 warden at spawn:** delay its first patrol until the player moves,
   or move the patrol out of the spawn slice? Low priority, since Level 3 is
   outside the Prologue.

Decided on 2026-12-02: one light per candle cluster; widen the calibration
jump; the Lamplighter wakes at the first seal; the Prologue is a compact hub.

## Stale or at risk

- **Specs verified on the corridor, not the hub:**
    - PERF-2: corridor numbers; the hub measured 12.1 ms avg / 17.7 ms p95 at
      the gallery before the candle clusters; re-measure.
    - TRV-1: describes the corridor route.
    - LOOK-2..5.
    - REN-3: "max 28 lights", but the hub now has 40; re-run
      `tools/light_audit.gd`.
- **Spec 009:**
    - LD-8 is still "proposed", though PRO-2 proves it.
    - LD-7 gives the bot 45 s; it now takes 55 s.
    - The "sees" fields in LD-3 are authored, not measured with rays.
- **Dead references:**
    - `make hub` and `prologue_hub.tscn` are cited in the Makefile help,
      `009`, `tools/capture.gd` and a `main.gd` comment, but neither exists.
    - The Makefile help still says "Jewel Thief 4D".
- **Exterior pieces (from the relief PR's reviews, unchanged on main):**
    - the tide engine's north buttresses stand up to 0.65 m into the Chart
      Hall, from its floor to about 4.7 m, and its corner piers there sink
      0.35 m into the hall's south wall;
    - the loft's west buttresses dip into the top of the gallery;
    - the tide engine has no south merlons where nothing stands beyond it.
    Nothing tests the exterior MultiMeshes; fix with the roofs pass.
- **Fall restart in the hub** (found reviewing PR #18): `_reset_demo` puts
  Alis on the gallery floor, not the roof, and keeps `story_seen` and the
  opened wards while the seals and the Heart reset. A fall from the roof before
  the first shift skips the entrance, and the seals' and Heart's beats do not
  replay; a retaken Heart gives no direction, as its ward is already open.
  Decide the hub's restart point and what a fall resets.
- **HUD "EXIT OPEN"** shows once the Heart is taken, even when the Orrery is
  unsolved and the tide engine is still warded.
- **HUD:** the directive panel covers about 15-20% of every hub frame and
  says "CALIBRATION" even at the tide engine.
- **HUD shots at 1920x1080:** the reference laptop's screen cannot fit the
  window, so `make shots` takes them at 1850x1040 (`capture.gd` now says so).
- **Never measured:**
    - a playtest of any kind, so "sellable" is unproven.

## Play and check

- **Play:** `make godot`, or the docs site's **Play** page (latest `main`).
  You go from the roof, through the gallery seal (which wakes the Lamplighter)
  and the Orrery Wing, up the Bell climb and the Bell's Throat, to the Folded
  Heart and out through the sea gate. **H** shows the controls and the brief.
- **Check:** `make ci` runs everything CI runs (the pre-push hook runs it too).
  `make shots`, `make profile` and `make renderer-check` need a window.
  `tools/check_repo_settings.sh` reads back the GitHub settings.
- **Process:**
    - Work on feature branches, through PRs from the templates, with a
      Conventional Commit title (the `pr-title` check).
    - Squash merges only. Every check must pass, and the maintainer reviews;
      the maintainer, or an agent asked to merge, uses `gh pr merge --admin`.
    - Agents never push to `main`.
- **Art and audio:** `make art` regenerates them from `tools/`. The generators
  are the source of truth; commit their output.
