# ADR 0034: Level Three's spawn is safe until she moves

- **Status:** accepted (built 2026-12-10); amended by [ADR 0039](0039-an-index-sighting-returns-to-a-latch.md)
- **Date:** 2026-12-10 (raised 2026-12-02)
- **Specs:** 013, 018 (LD-11)

## Context
A probe stood Alis still at each chapter's spawn for 60 seconds. In Level
One the nearest guard came to 7.1 m and in Level Two to 46.6 m, with no
catch. In Level Three the West Index Warden walked to 1.0 m of her, spotted
her after **3.7 seconds**, and the chapter restarted. A player who reads the
chapter's opening notice, or looks round, is caught before she has done
anything.

## Options
1. **The wardens hold their posts until she moves** (or shifts) for the
   first time. Easy to read; the patrol then starts as built.
2. Move the West warden's route away from the threshold slice.
3. A grace time at the chapter's start (the existing `watch_grace`).

## Decision
Option 1: the bot routes are unchanged once she moves, and no layout
changes. Option 3 only delays the problem.

## Consequences
- `index_wardens_waiting` holds the wardens (no move, no sight) until she
  moves 0.25 m or shifts from where the chapter, or a reset, put her.
- `_test_index_spawn_is_safe`: 60 s still at the threshold, not caught and
  the West warden at its post; her first step starts the rounds. Without the
  hold it fails as the probe did ("caught true").
- The whole-chapter run and its checkpoint tests still finish (98 s).
