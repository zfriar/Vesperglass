# ADR 0034: Level Three's spawn is safe until she moves

- **Status:** proposed (to be built and proven in this goal run)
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

## Recommendation
Option 1: the bot routes are unchanged once she moves, and no layout
changes. Option 3 only delays the problem.

## Consequences
A test: standing still for 60 s at the spawn must not be caught; then the
whole-chapter bot run still finishes.
