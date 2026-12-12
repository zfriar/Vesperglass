# ADR 0039: An Index sighting returns her to a latch

- **Status:** accepted (decided by the maintainer 2026-12-11; not built yet)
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
- The Index needs latches between the threshold and the east door, if
  the current ones are too far apart.
- Tests: `_test_index_spawn_is_safe` is extended: one step from the
  spawn, then 20 s still, with no catch. A new test catches her past a
  latch and expects a return to that latch, with relics kept.
- ADR 0034's hold stays: it is still useful while she reads.
