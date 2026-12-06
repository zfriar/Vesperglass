# ADR 0018: Level One is a hub with a watch in the world's slice

- **Status:** accepted
- **Date:** 2026-12-05
- **Specs:** 016 (L1-1 to L1-10), 015 (adversaries rise), LD-11

## Context
The maintainer played Level One after the Prologue pass and said it was a
letdown: simple, no harder than the Prologue, no adversaries, and "a straight
hall in an open room". The audit (spec 016) agreed. The level was one strip
along `x`. The bot crossed it in 12 s. No one was there.

The Prologue already had a hub builder (ADR 0005) and a room graph in data
(ADR 0006). It also had one adversary, the Lamplighter (ADR 0008). Spec 015
said that Level One has no enemy. That contradicted LD-11, which says that
the challenge rises in each chapter.

## Decision
1. **The Ward is a hub.** `levels/ward_hub.gd` holds its room table:
   a landing, a square, three spokes (the Row, the Registry, the belfry) and
   the Chord Tower. `HubBuilder` builds it with the same code as the Prologue.
   `HubBuilder.new(owner, rooms, links)` takes the table. `build_shell()` makes
   the walls, doors, stairs and lights. Each level adds its own puzzles.
2. **The Night Watch is a tier-0 adversary.** Many eyes, not one clever eye.
   The watchmen walk rounds in the world's slice only (w 0 to 1.3). If a
   watchman sees Alis, she goes back to her last latch, and her latches stay
   tuned. They reuse the Index wardens' code with a teal lantern.
3. **The watch's slice is part of the puzzles.** Racks (the Row) and chord
   shutters (the tower doors) are solid in every slice except the world's. So
   she must go into the watch's slice to pass them, and she must do it behind
   a watchman's back.
4. **The Ward wakes.** When the third latch rings, shutters close the tower
   doors and the watch gathers at them. The way to the gate is a crossing in
   the watch's slice.
5. **Adversaries rise in each chapter.** Spec 015 now says this. Each chapter
   adds a new enemy or a harder axis, not only harder geometry.

## Consequences
- A second level uses the hub builder. Changes to the builder now affect two
  levels. The graph test checks both.
- The world-slice reach test (WS-2) cannot use "nothing past x" in a district.
  It now checks a region past the gate.
- The watch's catch is costly: the last latch can be far away. The playtest
  must decide whether that is too costly.
- The watchmen look like the Index wardens. A model of their own is a look
  item.
- A restart does not rebuild the level, so the Ward's waking must be undone
  in code (`_sleep_the_ward`). Any later state change of this kind needs the
  same undo, and a test for it.
