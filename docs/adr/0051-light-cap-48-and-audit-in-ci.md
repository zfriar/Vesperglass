# ADR 0051: Light cap 48, and the light audit fails the tests

- **Status:** accepted (the maintainer, 2026-12-12: "Raise the cap to 48
  and max_renderable_lights to 128"). [ADR 0029](0029-the-chart-halls-light-budget.md)
  stays open, with the new numbers.
- **Date:** 2026-12-12
- **Specs:** 002 (REN-2), 007 (PERF-1), 020 (SHIP-10)
- **Supersedes:** the cap value in [ADR 0002](0002-compatibility-renderer.md)
  (16). The rest of ADR 0002 stays.

## Context
The Compatibility renderer gives each mesh at most `max_lights_per_object`
omni and spot lights. It drops the others without a warning. REN-2 says that
no surface that matters for lighting is reached by more lights than the cap.
ADR 0002 set the cap to 16, when the Prologue was the corridor.

The hub replaced the corridor, and nothing checked REN-2 again:
`tools/light_audit.gd` ran only by hand. On 2026-12-12 the audit found 15
surfaces over the cap in the Prologue (the worst: the merged Keep
foundations, 41 lights) and 5 in the Index (20 lights). The Prologue also
had 66 lights, over `max_renderable_lights` (64).

The dropped lights were found by a capture that changed from run to run
(HANDOFF item 8, the `hub_warden` view). Which lights a mesh keeps can change
at each launch, so a stone block was lit on some runs and dark on others,
on unchanged code. In the captures, a surface without its lights shows as a
flat, dark-blue slab next to warm, lit walls.

## Options
1. **Raise the cap to 48 and `max_renderable_lights` to 128.** The worst
   surface has 41 lights, so 48 leaves room. The renderer loops only over
   the lights that reach a mesh, so the cost is only the lights that were
   dropped before.
2. **Split the big merged meshes into cells**, so each one has fewer lights.
   Spec 010 measured this: +2 to +3 ms, from more draw calls. It also does
   not help the big single slabs (floors at 24 to 26 lights).
3. **Fewer lights** (smaller ranges, more clustering, as PRO-7 did for the
   candles). This is option 1 of ADR 0029. It changes the look of each room,
   and it also saves frame time.
4. **Do nothing.** The game keeps dropping lights, and the dropped ones can
   change at each launch.

With option 1, 2 or 3, the audit runs in `make test` with `--strict`: a scene
with a surface over the cap, or more lights than `max_renderable_lights`,
fails the tests. The audit fails on today's settings, so the check can fail.

## Why this is the maintainer's
ADR 0029 (proposed) is about the Chart Hall's frame time, which is over the
budget on a warm laptop. Its options take away light or shadow to save
time. Option 1 here adds about 0.7 to 1.0 ms in the same hall, because the
lights that were dropped now render. The dropped lights were a hidden
saving that ADR 0029's numbers include.

## Decision
Option 1, with the strict audit in `make test`. The maintainer chose it.

## Recommendation (as proposed)
Option 1 now, with the strict audit: the look is right, the same on every
launch, and the cost is small. Then decide ADR 0029 with the true numbers.
If ADR 0029 takes its option 1 (fewer key lights), the cap can come down
again, and the strict audit says how far.

## Evidence
- **The cause.** With the cap at 48, the block in `hub_warden` has the same
  brightness on every run (36, 36, 36, 37; at 16 it was 7 or 23). The per-object
  cap alone fixes it (37, 37, 37 with `max_renderable_lights` at 64).
- **The cost** (`tools/profile.gd`, the reference Intel iGPU, runs at 16 and
  48 in turn, so that heat affects both): within noise in 13 of 14 views; the
  Chart Hall, where the most lights were dropped, is about 0.7 to 1.0 ms
  slower. The first run of the four was about 4 ms faster in all views, from
  a cold GPU: one pair of runs is not enough.
- **The look** (`shots/contact_89_light_cap_48.jpg`, all 133 views at both
  caps): the dark slabs in the Chart Hall and the hall wall take their
  candlelight. ATM-3 in the candle view changes from a miss to a pass; the
  LOOK-3 values change by less than 1%.

## Consequences
- A new light that a surface cannot take fails the tests where it is added,
  not in a capture months later.
- If a later room needs more than 48 lights on one surface, the audit names
  it. Then choose between this cap and options 2 or 3, with the profile.
- Speed work comes at the end (feel first). When it does, options 2 and 3
  are the first candidates.
