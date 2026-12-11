# ADR 0035: A chapter played again keeps the save

- **Status:** accepted (built 2026-12-10; the maintainer can change it)
- **Date:** 2026-12-10
- **Specs:** 020 (SHIP-5, SHIP-1a, SHIP-1b)

## Context
SHIP-5 asks for a chapter select: a finished chapter can be played again
from the title. The save held only one chapter, the one she is in, with its
last checkpoint. Each chapter saves itself when it starts and at each
checkpoint. If she played an earlier chapter again, that chapter would write
over the save, and her furthest checkpoint would be lost.

## Options considered
1. **A replay writes no save** until she goes past the furthest chapter she
   has reached. The save records that furthest chapter.
2. **One save slot for each chapter.** This makes the save format larger,
   and CONTINUE must then choose a slot.
3. **A replay writes the save as normal,** and the title warns her first.

## Decision
Option 1.
- The save gains `furthest`, which a save never lowers. A save made before
  this change counts its chapter as the furthest.
- The finished chapters are every chapter before `furthest`. The title shows
  CHAPTERS only when there is one.
- A replay (`SaveGame.replaying`) starts the chapter at its beginning and
  restores no checkpoint. A save for a chapter at or before `furthest` is
  not written. A save past `furthest` is written, and the replay ends.
- The title clears `replaying` when she returns to it.
- BEGIN AGAIN still replaces the chapter and its checkpoint, but keeps
  `furthest`, so the chapters she has finished stay open.

## Consequences
- CONTINUE always goes to the save she made in normal play.
- A replay of the chapter she is in now also starts fresh and keeps her
  checkpoint.
- Tests: `_test_chapter_select_save` (unit) and `_test_chapter_select`
  (smoke) prove the rule. When the guard is removed, both fail.
