# Handoff

Where the project stands, what is next, and what needs a human. This file
holds the current state only: the history lives in `git log`, the
[ADRs](docs/adr/README.md) and the devlog (`docs/devlog/`).

**Status (2026-12-02).** The Prologue is the hub, from the roof arrival to the
sea gate, and a bot plays it end to end. The browser build deploys from `main`
to the docs site. Specs PRO-1..6 and PRO-8 are verified. PRO-7 (60 fps every
frame) is still partial after the candle clusters ([ADR 0010](docs/adr/0010-candle-clusters.md)).
The repository is hardened: reviewed, checked squash merges and pinned
actions ([ADR 0009](docs/adr/0009-feature-branches-and-local-gates.md)).
**The weak point is the look.** The maintainer finds it cartoony and
repetitive, and no stranger has played it yet.

## Goal for the next milestone (M6: atmosphere and proof)

> Three uncoached players finish the **browser** Prologue in 8-15 minutes and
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

ATM-1, 3 and 4 are partial: they need key lights and roofs, not grading.

1. **A web quality tier** (S, next). The maintainer plays natively; only the
   docs site's Play page needs frame rate. When `OS.has_feature("web")`, cut
   the cost: the stone shader's face detail fades closer (`face_fade_*`),
   a 0.75 render scale, no MSAA, and tighter candle clusters. Native keeps
   full quality. Measure web frame times in Chrome for both tiers.
2. **The feature mosaic** (S). Per-level kits and flagstone floors landed
   (ATM-11, ADR 0012). The mosaic now appears only in the Chart Hall, the vault and
   the Ward's archive, but up close it still reads as a fine pixel grid. Give
   it larger tesserae, uneven grout and a compass-rose design for the hall.
   Soot under specific fittings and sills (rather than the even streaks
   across the walls) can come with the fittings.
3. **Sconces, lanterns and soot** (S). The chandeliers and candelabra are
   ornate now (ATM-10). Give the wall candles and lanterns the same lathe and
   sweep treatment, and add soot above each flame on the stone.
4. **First-person hands** (S, ATM-12): rebuilt (ADR 0014), and partial. Next,
   an asymmetric pose: the left hand raising the Seamfinder, the right holding
   a tool, through `Hands.arm`. Creases that follow the knuckles and wrist.
   Then the maintainer's eye: if they still read "off", say which part.
5. **Renderer spike, spec and an ADR** (M), which confirms or supersedes
   ADR 0002. Pick the best out-of-the-box open-source option for the game,
   whether that is Godot or not, and take as much C++ learning as fits around
   it (lessons, desktop-only experiments). The browser build ships only
   Compatibility, and a GDExtension needs a matching wasm build there. Use paired A/B (`tools/profile.gd --ab=...`) at the gallery, Chart Hall
   and roof, for these setups:
    - (a) Compatibility as it is now;
    - (b) Compatibility plus AO baked onto the static shell only (this reopens
      ADR 0010's case against baking);
    - (c) Forward+ on the desktop with SSAO, SSIL and volumetric fog;
    - the web build's frame times in Chrome for (a) and (b).

   Godot's web export is Compatibility-only, so Forward+ could only ever be a
   desktop upgrade.
6. **Relief and roofs** (M). The hub walls are flat slabs
   (`levels/hub_builder.gd`), every room is open to the sky, and the mosaic
   floor is everywhere. Add plinths, string courses, cornices, deep door
   reveals and ribs every 4-6 m, rib vaults over the hall and tide engine, and
   flagstones outside. Done when no unbroken wall run is longer than 6 m and
   every room has a roof or a stated reason for its sky.
7. **Calibration jump** (S-M, decided). Slice stairs A (`w` 0-2.7) and B
   (3.3-5.7) share no `w` at all (`main.gd` `_build_calibration_gallery`), which
   breaks TRV-4's ≥0.4 overlap. Widen the overlap so the first jump needs no
   shift. Then teach the mid-air shift in a safe beat (a fall under 1 m) before
   the Bell steps, with a bot route proof for each.
8. **Retire the corridor fixture** (M). 10 of LOOK-1's 13 shots and many
   smoke checks still use `tests/fixtures/prologue_corridor.tscn`.
   Port the shots, then the checks, then delete `prologue_layout`, the corridor
   branch of `_build_level`, `_add_vault` and the unused `_dress_keep` parts.
9. **Spec and ADR for splitting `main.gd`** (L, after 8). Move it in this
   order:
    - (a) the prop kit (candelabra, arches, windows) into `levels/props.gd`;
    - (b) the three hub rooms still built by hand (gallery, annex, Orrery),
      which ADR 0006 says should come from the table;
    - (c) the HUD into `hud.gd`;
    - (d) levels 1-3 last.

   Hold the bot route time to ±1 s and the per-viewpoint pixel diffs under a
   threshold, and get `main.gd` under 3,000 lines.
10. **Uncoached playtests** (S each, repeated after 1-5). Create
   `specs/playtests/` and run three. Then tune the Orrery (TRV-9) and the
   warden (band 0.6, retune 0.45 w/s, hearing 7/11 m are guesses), and add one
   route proof with the warden **on**.
11. **Keep the learning track in step** (S-M):
    - Add a lesson on drift and shear (the Orrery depends on them, and they
      have neither a lesson nor a row in `the-maths.md`).
    - Add golden-value tests that feed the same inputs to Catch2 and the
      GDScript property tests.
    - Enforce CPP-1's "no warnings" with `-Werror` in CI.
    - Fix "seven lessons" to nine in `prototype/cpp-console/LEARNING.md`.

## Decisions needed

1. **Renderer** (after step 5): stay on Compatibility everywhere, or add
   Forward+ for the desktop build only, so the two builds look different?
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
- **HUD:** the directive panel covers about 15-20% of every hub frame and
  says "CALIBRATION" even at the tide engine.
- **HUD shots at 1920x1080:** the reference laptop's screen cannot fit the
  window, so `make shots` takes them at 1850x1040 (`capture.gd` now says so).
- **Never measured:**
    - web performance (PUB-6 only checks that it boots);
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
