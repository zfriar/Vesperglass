# ADR 0031: What a fall in the hub resets, and where she comes back

- **Status:** accepted (built 2026-12-10; the maintainer can change it)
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

## Decision
1. **A fall returns her to the last checkpoint with everything she has,**
   in every chapter. This is what Levels One and Two already did; the
   Prologue (outside the wing) and the Index before Act III now do it too.
   In the Prologue the checkpoint before the wing is the roof, so a fall
   before the first shift puts her back at the entrance (ADR 0025). In the
   Index the wardens hold again until she moves (ADR 0034), with the same
   grace as after a catch.
2. **`R` restarts from the checkpoint,** as the controls say: the chapter is
   built again and the last checkpoint's snapshot is restored onto it (the
   CONTINUE path, ADR 0022), so what she did after the checkpoint is undone.
   Until now `R` restarted the whole chapter.

A live restore of a snapshot onto a played chapter was rejected: the restore
only adds what the snapshot holds (a relic taken after the checkpoint would
stay taken), so it would need a full reset to the built state first.

## Options considered
1. **A fall is a checkpoint restore:** she comes back at the last checkpoint
   with everything she had there (the same snapshot a load uses). Nothing she
   earned is lost and nothing replays out of order.
2. Keep the current reset, and make the beats replay when their items reset.
3. Before the first shift, a fall puts her back on the roof.

## Consequences
- A fall costs only the time since the checkpoint. `_test_fall_keeps_progress`
  (traversal) proves it in the Prologue and the Index; with the old reset it
  fails in both.
- A fall keeps progress made after the checkpoint, so a later checkpoint
  must never assume that she has lost it.
- `R` reloads the chapter in play (`_restart_from_checkpoint`); a test
  fixture, which saves nothing, still restarts the chapter. The smoke test
  takes the wick after a checkpoint, presses `R`, and requires the lens kept
  and the wick back; with the old reset it fails.
