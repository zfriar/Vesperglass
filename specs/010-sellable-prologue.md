# 010 A sellable Prologue (overnight goal, 2026-12-01)

The maintainer asked for an unattended run toward a Prologue good enough to sell:
it looks like the mood board, it teaches real 4D math, and it has a genuine
reinforcement-learning-style adversary. One night will not finish a game, so
this spec names what "good enough to judge in the morning" means, and HANDOFF
records what is left.

**Goal:** `make godot` goes from the title into the hub Prologue. Alis arrives on
the roof and learns `w` by doing. Every room reads as Vesperglass Keep, and a
warden who cannot see `w` hunts her by belief. The math behind the slices and
the warden is taught in the C++ learning track and on the docs site.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| PRO-1 | The title starts the hub Prologue; the corridor layout is retired from play; every traversal proof (critical path, wards, sweeps, fall restart) runs on the hub. | `make test` (title boot, traversal suite) | verified (title -> `main.tscn` is the hub; traversal suite runs on it; corridor kept only as `tests/fixtures/prologue_corridor.tscn` for its smoke checks) |
| PRO-2 | Arrival (M2): Alis starts on the roof, sees the Keep before any explanation, and makes her first shift within 60 s in a scripted run; no notice longer than 2 lines appears before that first shift. | traversal test metric | verified (roof arrival through the tidal hatch; bot: first shift 0.5 s after reaching it, notices before it at most 2 lines) |
| PRO-3 | The HUD is a lens, not a manual: the control list is hidden until H (or first need), tool panels appear only once a tool is usable, and the always-on HUD covers less of the screen than before (capture comparison). | unit test of HUD state; before/after capture | verified (controls in the field log, tool readouts only in use; smoke test, mutation-checked) |
| PRO-4 | Every hub room is dressed against the mood board: a warm local light pool, jewel glass or brass, Gothic structure (arch, rib, buttress or tracery), and a set piece that says what the room is. Each passes the shot statistics. | `tools/capture.gd` hub viewpoints, contact sheet in `shots/` | verified (Gothic exterior, dressed tide engine, sea gate, vault, balcony, loft, service run: `shots/contact_06_keep_exterior_and_rooms.jpg`; `make shots --strict` passes on all 17 hub viewpoints, none blown, worst crush 17.6% at the gallery door, under the 20% limit). Ceilings are open to the sky: a look decision for the maintainer |
| PRO-5 | A warden patrols the hub as a partially observing agent: a particle-filter belief over Alis's `(x, z, w)`, updated by sight (line of sight **and** a shared slice) and by the seam hum; patrol chosen by value iteration over the room graph weighted by belief; being seen in-slice and close restarts from the checkpoint. | unit + property tests (belief stays a distribution, Bellman backup contracts, VI converges); traversal test: seen in-slice is caught, shifted out of slice is not | verified ([ADR 0008](../docs/adr/0008-belief-warden.md); unit + property tests, mutation-checked; traversal test: unseen out of band in its cone, caught in band). Route proofs run with the warden off |
| PRO-6 | The math is learnable: C++ lessons on value iteration and on the particle-filter belief pass under CTest, and a docs page maps each 4D and agent idea to its lesson and its game code. | `make learn`, `make docs` | verified (lessons 08 value iteration and 09 belief: 33/33 CTest, no warnings; `docs/guides/the-math.md` maps every idea to its lesson and game code) |
| PRO-7 | The hub runs at 60 fps or better on the reference iGPU from the busiest viewpoint. | `make profile` | partial: the moon renders 2 cascades over 50 m (was 4 over 80) and candle tails are trimmed (candelabrum 9.5 -> 8 m, chandelier 13 -> 10.5 m): paired A/B -0.9 to -1.3 ms avg and p95 indoors, look checked (`shots/contact_07_light_budget.jpg`, strict stats pass). p95 is still 16-18 ms when the laptop is hot, so 60 fps is not held every frame. Candle clusters (Decision 5, option A): the hub's 33 candle lights share 19 key lights (leader clustering, 9 m on one floor; `levels/light_clusters.gd`, two Hypothesis-style properties mutation-checked, a smoke check that every fixture stands in a warm pool): 54 -> 40 lights, paired A/B -1.3 ms gallery, -0.5 ms Chart Hall, -0.6 ms roof (`shots/contact_08_candle_clusters.jpg`, strict stats pass). See "PRO-7 findings" below |
| PRO-8 | Morning handoff: HANDOFF says how to play the new build and what feedback is wanted; the first devlog entry is on the docs site (PUB-4). | `HANDOFF.md`, `make docs` | verified (HANDOFF: play guide, feedback questions, overnight commits; devlog entry "A night on the roof") |
## PRO-7 findings (2026-12-02)

**Note (2026-12-10, SHIP-10):** the absolute frame times below and in the
PRO-7 row were taken with the desktop's vsync still on (Wayland), which also
clocks the GPU down. The paired differences stand. Current numbers: spec 020,
"SHIP-10 findings".

Run-to-run drift on the reference laptop is about 2-4 ms (heat), larger than
most single changes, so a before-run and an after-run prove nothing. What
works: compare old and new settings in the same process, alternating every
2 seconds, and read the paired difference. Measured that way:

| Cost or change | Chart Hall | Gallery |
| --- | --- | --- |
| All omni lights off (reference) | -4.6 ms GPU | -3.6 ms |
| Moon shadow off (reference) | -2.9 ms | -2.0 ms |
| MSAA 2x off | -1.3 ms | -0.5 ms |
| 2 cascades over 50 m | -1.3 ms | -0.8 ms |
| Candle ranges x0.7 | -1.5 ms | -1.3 ms |
| Softer shadow filter, glow, fog off | about 0 | about 0 |
| Cut 7x the triangles (911k -> 124k, size-fitted primitive segments) | no change | no change |
| Split big meshes into 8 m light cells (fewer lights per object) | +2 to +3 ms: draws 1,803 -> 2,986 | slower |

The hub is bound by per-pixel lighting and the shadow pass, not by triangles,
and each extra draw call costs more than a smaller light list saves. The next
real gains need a lighting design decision: fewer, larger light pools per
room (one warm key light per candelabrum cluster instead of one per stand),
or baked light for the static rooms.

## Order of work

Most visible value first, every step committed only with `make test` green:
PRO-2 + PRO-3 (arrival and HUD), PRO-1 (hub becomes the game), PRO-4 (dressing),
PRO-5 + PRO-6 (warden and its math), PRO-7, PRO-8.

## Guard rails for the unattended run

- Never push, never add remotes; commits use the noreply identity and pass the
  pre-commit leak hook.
- No paid services, no downloads of third-party assets or code.
- Original work only: homage to the genre is fine, nothing derivative.
- If something needs the maintainer's taste or a decision, record it under
  "Decisions needed" in HANDOFF and keep going on something else.
