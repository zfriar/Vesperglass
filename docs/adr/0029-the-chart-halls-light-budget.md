# ADR 0029: The Chart Hall's light budget

- **Status:** proposed (a look decision for the maintainer)
- **Date:** 2026-12-10
- **Specs:** 020 (SHIP-10), 010 (PRO-7)
- **Related:** [ADR 0051](0051-light-cap-48-and-audit-in-ci.md) (accepted,
  2026-12-12): the cap is 48, so the lights that were dropped now render.
  This costs the hall about 0.7 to 1.0 ms more. The numbers below are from
  before that change.

## Context
With the frame time measured honestly (ADR 0028), every view passes when the
reference laptop is cool, but the Chart Hall reaches 18.2 ms p95 when it is
warm. The hall is bound by the GPU: its local lights cost about 2.6 ms and
the moon's shadow about 1.7 ms GPU and 1.5 ms CPU (spec 020, "SHIP-10
findings"). The candles already share key lights (ADR 0010). The light audit
(`tools/light_audit.gd`, 2026-12-10) shows the Prologue at 61 lights of the
renderer's 64, and 14 of its large surfaces touched by more than the 16
lights an object can take, so some of their lights are dropped already.

## Options
1. **Fewer key lights in the hall:** larger candle clusters, or the wall
   candles as emissive glow with no light. Keeps the moon. Changes the pools
   of warm light on the floor.
2. **No moon shadow indoors:** the directional shadow off while she is under
   a roof (the roof rule of ADR 0020 already knows where that is). Saves the
   most CPU. The moonlight through the windows loses its shadow shapes.
3. **A lower default quality preset on integrated GPUs:** the game picks
   "balanced" when the adapter is an iGPU (render scale, bloom, the shadow).
   Keeps the art; the player can raise it.
4. Accept the warm-laptop overshoot (about 1.5 ms, 9%).

## Recommendation
Option 2, then measure; then option 1 for the Prologue as a whole, which also
brings it back from the 64-light limit and the per-object cap.
Option 3 is a safety net for weaker machines either way.

## Consequences
Options 1 and 2 change the look and need a contact sheet against the mood
board before they merge.
