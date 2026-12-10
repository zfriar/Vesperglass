# ADR 0022: A checkpoint saves a snapshot of the chapter, found by reflection

- **Status:** accepted
- **Date:** 2026-12-09
- **Specs:** 020 (SHIP-1b verified for the Saltbreak; SHIP-1c proposed)

## Context
SHIP-1b saves a checkpoint inside a chapter. The save must hold the state the
checkpoint needs: gates opened, the beacon lit, pickups taken, the tools
earned. If the save does not hold one of these, a loaded game can put Alis
behind a closed gate.

We examined two methods:

- **Replay.** Save a list of events (took the lens, lit the beacon). On load,
  build the chapter and run the events again through the game's own code.
  The doors and lights are correct because the same code sets them. But each
  progress site in `main.gd` (23 at this time) must record its event, and
  each new site in a new chapter must too. A site with no record is a
  softlock that no test finds.
- **Snapshot.** Save the state itself. On load, set the state, then set the
  visuals that follow from it.

## Decision
1. **A snapshot, found by reflection.** `capture_progress()` saves each
   script variable of `main.gd` that is a bool, an int, or a typed array of
   bool, int or String, except the names in `PROGRESS_TRANSIENT` (state in
   flight, the view, settings, a test switch). A new progress flag is saved
   with no change to the save code. The snapshot also holds the stories told,
   the relics taken, the latches tuned, the slice-block bands that moved since
   the build, the chalked blocks, and the checkpoint.
2. **Visuals from state.** `restore_progress()` sets the values, then
   `_restore_chapter_effects()` sets the models and lamps that the values
   control (the lens, the wick, the seal, the beacon lamp, the chalk case).
3. **A fingerprint test.** `progress_fingerprint()` records the whole chapter:
   the values, every array of plain values (by its own reflection, so an
   untyped list that the save skips still shows), each block's band, and each
   collider's switch, 3D node's visibility and lamp level outside the slice
   blocks and the kites. `_test_level_two_checkpoints` records the
   fingerprint at each checkpoint of the whole Saltbreak run. It then builds
   the chapter again from each save, through JSON, and requires the same
   fingerprint. From the last checkpoint, the bot finishes the chapter.
4. **A save from another build is refused.** The save holds the number of
   slice blocks. Blocks are keyed by their place in the build, because the
   engine names some blocks itself. If the count does not agree, the restore
   changes nothing and she starts the chapter.
5. **Tool marks are not progress.** The Anchor's mark and the Spool's mark
   are lifted on load. Their charges are kept. A lost mark costs time, not
   the chapter.

## Consequences
- A new progress flag is saved automatically. A new visual that a flag
  controls must go into `_restore_chapter_effects`; the fingerprint test
  fails until it does. Mutations checked: no beacon lamp, no chalk case, and
  the lens flag made transient (each fails the test at checkpoint 1).
- **Limit:** if a flag is made transient by mistake and nothing visible
  follows from it, the test does not find it. Add a name to
  `PROGRESS_TRANSIENT` only for state that a load must clear.
- Only chapters in `CHECKPOINT_CHAPTERS` save checkpoints. The other
  chapters continue from their start (SHIP-1a) until each gets its own
  restore effects and its own checkpoint test (SHIP-1c).
- A save of version 1 (the chapter only) still continues.
