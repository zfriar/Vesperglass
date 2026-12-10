# ADR 0021: Save the chapter first; tests never touch the player's save

- **Status:** accepted
- **Date:** 2026-12-09
- **Specs:** 020 (SHIP-1a; SHIP-1b proposed)

## Context
The game had no save. A game of seven chapters cannot be played as a game
without one. SHIP-1 asked for a save at each checkpoint with "her tools and the
chapter's state". The checkpoints inside a chapter are set after gates open
and latches are tuned (the Ward gate, the lamp walk, the Saltbreak). A save of
the position without that state can put Alis behind a closed gate: a softlock.

Every test and capture also loads a chapter. A save made on arrival in a
chapter would overwrite the maintainer's save each time `make test` runs.

## Decision
1. **The chapter first (SHIP-1a).** The save holds the chapter she has
   reached. CONTINUE starts that chapter from its start. A chapter's tools come
   from `TOOLS_BY_STAGE`, so they are right with no more data. A win saves the
   next chapter, so a player who quits at the end screen continues into it.
   Checkpoints with each chapter's gates are SHIP-1b: each chapter must say
   which of its states a checkpoint needs, and a test must load each one.
2. **Real play only.** A chapter saves only when it is the tree's current
   scene. The game reaches a chapter with `change_scene_to_file`, which makes
   it the current scene. Tests and captures add the scene under the root, so
   it is not, and they never write the save. No environment flag is needed.
3. **JSON, not ConfigFile.** `user://save.json` holds a version and the
   chapter. A corrupt ConfigFile makes the engine print an error, which fails
   `make test` and alarms a player; `JSON.parse` only returns an error code.
   A save that is missing, corrupt, of another version or names no known
   chapter counts as no save, and the game starts new.
4. **A new heist over a save asks twice.** CONTINUE takes the focus; BEGIN
   HEIST needs a second press, so one stray click cannot lose three chapters.

## Consequences
- A player who quits mid-chapter replays that chapter from its start, until
  SHIP-1b.
- A new chapter must be added to `SaveGame.CHAPTERS` and `NEXT_CHAPTER`.
- After the last chapter's win, CONTINUE starts the last chapter again;
  chapter select (SHIP-5) gives the finished game its menu.
