# ADR 0026: The Ward's phase baffle keeps its side channel

- **Status:** accepted (default; the maintainer can reverse it)
- **Date:** 2026-12-05 (recorded 2026-12-10)
- **Specs:** 014 (WS-4)

## Context
The level-design review found that a player can walk round the end of the
Ward's phase baffle in its own slice. The baffle is meant to make her shift.
But the smoke test keeps the side channel on purpose, as a second answer:
"reward shifting slices or using its narrow side channel".

## Decision
The side channel stays. Two answers to one obstacle reward a player who
looks, and the shift is still taught by every other gate in the Ward.

## Consequences
- The baffle does not force a shift. If a playtest shows that players miss
  the shift because of the channel, extend the baffle rail to rail and remove
  the smoke check's second answer.
