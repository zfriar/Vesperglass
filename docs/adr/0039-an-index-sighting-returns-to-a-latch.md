# ADR 0039: An Index sighting returns her to a latch

- **Status:** accepted (decided by the maintainer 2026-12-11; built 2026-12-11)
- **Date:** 2026-12-11
- **Specs:** 013, 018 (LD-11); amends ADR 0034
- **Source:** the agent-brief review (B1, question 1)

## Context
In Levels One and Two, a sighting sends Alis back to her last latch. In
Level Three, a sighting before the east door restarts the whole chapter
(`_handle_index_guard_spotted`, then `_reset_demo`). Only act three
returns her to a nearer point (the east door).

ADR 0034 holds the wardens until she moves. A review probe found that
this is not sufficient: the West Index Warden posts at (2, 0, 0), 1 m in
front of the spawn (1, 0, 0), in her slice (band 0.45 to 1.6, spawn
w 0.5). After one 0.6 m step in any direction, he catches her in 3.65 to
3.68 s. The chapter then resets. The player reads the opening notice and
loses the chapter before she makes a choice.

## Options considered
1. **Move the warden only.** Start his route 4 to 5 m from the spawn, or
   outside her slice. Keep the full-chapter restart.
2. **Move the warden, and return a sighting to the last latch,** as in
   Levels One and Two.
3. **No change.** Only shorten the opening notice.

## Decision
Option 2 (the maintainer's choice).
- The West warden's route starts at least 4 m from the spawn, or in a
  band that does not include the spawn's slice.
- Before the east door, a sighting in Level Three returns her to the
  last latch (or to the drowned threshold when she has none). The
  chapter does not restart. Act three keeps its east-door return.

## Consequences
- The Index stays hard, but one mistake no longer costs the whole run.
  This is consistent with ADR 0031's principle that the fall and catch
  cost matches what the player knew. The fall cost in ADR 0031 is still
  the maintainer's open decision; this ADR does not change it.
- The Index's latches are its checkpoints (`checkpoint_position`); the
  threshold is the first. No new latches were needed for this change.
- The tools' charges refill on a sighting (`_refill_chapter_tools`, shared
  with the reset): without it, two wasted Lures and a sighting left the
  Lure bay with no way through.
- As built, the West warden's band starts at w 0.9, just above her
  starting slice (w 0.5 reaches 0.85), and his post is at x 5. She meets
  him first as a ghost; the North folio (w 0.6 to 1.5) is still in his
  slice. Spec 018 FUL-7 lists the evidence.
- Tests: `_test_index_spawn_is_safe` is extended: one step from the
  spawn, then 20 s still, with no catch (fails with the old band). The
  smoke test catches her past a checkpoint and expects a return to that
  checkpoint, with relics, the Echo and refilled Lures.
- ADR 0034's hold stays: it is still useful while she reads.
