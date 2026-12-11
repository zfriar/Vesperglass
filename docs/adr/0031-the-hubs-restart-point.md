# ADR 0031: What a fall in the hub resets, and where she comes back

- **Status:** proposed
- **Date:** 2026-12-10 (found 2026-12-04, reviewing PR #18)
- **Specs:** 010, 012 (STO-4)

## Context
In the Prologue (outside the Orrery Wing, which has its own checkpoint) and
in Level Three before Act III, a fall calls `_reset_demo`: "The heist
restarts from the entrance." The whole chapter resets: the seals, the Heart,
the cradles. It keeps `story_seen` and some opened wards, so after a fall the
seals' and the Heart's story beats do not play again, and a retaken Heart
gives no direction because its ward is already open. A fall from the roof
before the first shift lands her on the gallery floor, past the entrance
(ADR 0025). Levels One and Two already return her to their checkpoint. Since
SHIP-1c every chapter can save and restore a snapshot at each checkpoint
(ADR 0022), tested at every checkpoint of every bot run.

## Options
1. **A fall is a checkpoint restore:** she comes back at the last checkpoint
   with everything she had there (the same snapshot a load uses). Nothing she
   earned is lost and nothing replays out of order.
2. Keep the current reset, and make the beats replay when their items reset.
3. Before the first shift, a fall puts her back on the roof.

## Recommendation
Option 1, with option 3 as its first case (the roof is the first checkpoint).
The snapshot code already exists and is tested at every checkpoint.

## Consequences
A fall costs only the time since the checkpoint, as in the chapters. The
restore must not replay a story beat that has played (the snapshot holds
`story_seen`).
