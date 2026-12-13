# ADR 0050: Decoration counts are a floor today, with the richer counts as printed targets

- **Status:** accepted (the maintainer, 2026-12-12)
- **Date:** 2026-12-12
- **Specs:** 011, 019
- **Source:** retiring the corridor fixture (HANDOFF item 7, #157)

## Context
The main smoke test ran on a corridor fixture, an early stand-in for the
Prologue. It set minimum counts of decoration from that fixture: 4 lit
banners, 4 moonlight shafts, 2 window light pools, 3 museum displays and
12 structural buttresses. When the test moved to the real Keep, the Keep
had fewer: 2, 1, 1, 2 and 6.

These counts measure how much decoration there is, not how it looks. The
look is judged by the capture sheets and by `shot_stats.py` (LOOK and ATM).

## Options
1. **Today's Keep as the floor.** The test fails only if the Keep loses
   decoration. It no longer pushes toward the richer look.
2. **Today's Keep as the floor, and the corridor's counts as targets.** The
   test fails below the floor, and each run prints `TARGET: lit banners 2
   of 4` until a target is met. This is how `shot_stats.py` treats its
   unverified ATM bands (printed as MISS, not a failure).
3. **The corridor's counts as failing minimums.** The test stays red until
   an art pass adds the decoration, and no other work merges.

## Decision
Option 2. The maintainer: "as long as the rendering is good we are fine
... we should probably go to 2." The floor keeps what the Keep has; the
printed targets keep the richer look in view without blocking other work.

## Consequences
- `tests/demo_smoke.gd` `_target(what, have, want)` prints the shortfall;
  `_check` holds the floor.
- When an art pass adds decoration, raise the floor to the new count. When
  a target is met, its TARGET line stops.
- A target is not a requirement of the look: if the Keep reads right with
  fewer banners, lower the target here, in a new decision.
