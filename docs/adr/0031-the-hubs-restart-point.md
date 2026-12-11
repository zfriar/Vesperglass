# ADR 0031: What a fall in the hub resets, and where she comes back

- **Status:** built, **waiting for the maintainer** (Claude accepted it alone on 2026-12-10; the fall penalty is a difficulty call, so it is the maintainer's)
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

## Open: how much a fall costs
Part 1 makes a fall cheaper than before in the Prologue and the Index: she
keeps what she collected after the checkpoint. The game is meant to be hard
and to get harder each chapter, so the maintainer chooses:

1. **Keep it (built now).** A fall costs the time since the checkpoint.
2. **A fall reloads the checkpoint, as `R` does.** She loses what she
   collected since the checkpoint, and nothing replays out of order. This is
   harsher and is a one-line change (`_handle_fall_death` calls
   `_restart_from_checkpoint`); the fall test changes to match.
3. **Back to the old rule** in the Prologue and the Index: a fall restarts
   the chapter. Levels One and Two stay as they are.

Claude's recommendation: option 2. It keeps the penalty, makes every
chapter the same, and keeps the snapshot as the one source of truth.

