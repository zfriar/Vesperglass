# ADR 0022: A checkpoint saves a snapshot of the chapter, found by reflection

- **Status:** accepted
- **Date:** 2026-12-09
- **Specs:** 020 (SHIP-1b, the Saltbreak; SHIP-1c, the other chapters)
- **Amended:** 2026-12-10 (SHIP-1c: tool marks, turned things, play-made
  blocks, the wing checkpoint)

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
   untyped list that the save skips still shows), each block's band and (if
   it does not slide or drift) its place, and each collider's switch, 3D
   node's visibility and lamp level outside the slice blocks, the kites, the
   sweep and the dome (they follow the clock or the slice). Named nodes are
   keyed by name, engine-named nodes by their place. Each chapter's
   checkpoint test records the fingerprint at each checkpoint of its whole
   run. It then builds the chapter again from each save, through JSON, and
   requires the same fingerprint. From the last checkpoint, the bot finishes
   the chapter.
4. **A save from another build is refused.** The save holds the number of
   slice blocks. Blocks are keyed by their place in the build, because the
   engine names some blocks itself. If the count does not agree, the restore
   changes nothing and she starts the chapter.
5. **Tool marks are saved** (amended). The first version lifted the
   Anchor's and the Spool's marks on load. That was wrong: the Index's Heart
   is left by a recall to a mark set below the fold ledge, before the ledge's
   checkpoint. The save holds the Anchor's place and slice, and the Spool's
   slice.
6. **Turned things and play-made blocks** (SHIP-1c). The save holds the
   Index rotor's offset and each block cradle's offset and turns; the
   restore places their blocks with the game's own code. The Ward's waking
   adds shutter blocks: a restore of an awake Ward wakes it first, so the new
   blocks take the same places. The block count in the save is the count the
   chapter built.
7. **The Prologue's wing checkpoint.** The Orrery wing keeps its own
   checkpoint for falls in the wing. The watcher treats it as a checkpoint,
   and a load resumes at the checkpoint set last.
8. **A capture waits one step.** A checkpoint set by a key press can leave a
   deferred change (a collider switched off) for the end of the frame. The
   watcher captures one whole step after it sees the change.

## Consequences
- A new progress flag is saved automatically. A new visual that a flag
  controls must go into `_restore_chapter_effects`; the fingerprint test
  fails until it does. Mutations checked: no beacon lamp, no chalk case, and
  the lens flag made transient (each fails the test at checkpoint 1).
- **Limit:** if a flag is made transient by mistake and nothing visible
  follows from it, the test does not find it. Add a name to
  `PROGRESS_TRANSIENT` only for state that a load must clear.
- Every chapter is in `CHECKPOINT_CHAPTERS`. A new chapter adds its name,
  its restore effects, a recorder on its whole run, and its checkpoint test.
- SHIP-1c mutations: no cradle restore (the Fold step and the turning bridge
  differ), no Ward waking (its shutters are missing), no wing resume (she
  loads at the hub's start). Before block places were in the fingerprint,
  the cradle bug was found only because the bot could not finish.
- A save of version 1 (the chapter only) still continues.
