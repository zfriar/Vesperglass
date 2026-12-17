# ADR 0052: The strongroom prototype is a trial, not a chapter

- **Status:** proposed (the run's decision, 2026-12-14; the maintainer
  judges the lock's feel at the end-of-run playtest, spec 022's pause point)
- **Date:** 2026-12-14
- **Specs:** 015 (the final lock, "prototype first"), 022 (CHP-2, CHP-15)

## Context
Spec 015 builds the finale's lock first as a prototype: two cells of the
tesseract, the master rotor, and one tumbler held by chalk. "The arc bends
if it is not fun." So the prototype must be playable now. It must also be
easy to change or remove, and it must not change the chapters' flow, their
saves, or their bot times (FUL-1).

The lock is under the Keep, near the Index's Heart (ADR 0046). No chapter
built today goes there. `main.gd` is at its line cap (CHP-15), and a new
chapter stage touches about 90 stage branches in it.

## Decision
- The prototype is a **trial**: its own scene (`strongroom.tscn`, stage
  `strongroom`), built by `levels/strongroom.gd` (`StrongroomTrial`) on a
  pure model, `levels/tesseract_lock.gd` (`TesseractLock`).
- `SaveGame.TRIALS` lists trials apart from `CHAPTERS`. The chapter select
  offers a trial once the chapter before it is won (its Chart plate is lit,
  or a later chapter is reached). A trial writes no save and lights no
  plate.
- **Two rooms, eight cells; she stands still.** The rooms are the lock's
  places -w (the room she stands in) and +x (behind its door). They never
  move; the cells turn through them. A cell's furniture rides with the
  cell: its face shared with a neighbor faces that neighbor's place
  (`TesseractLock.face_toward`). Each room is drawn as the lock's net: in
  her room game x, y, z are the lock's; behind the door game x is the
  lock's w. The plate is a plan of the places, the door at the top.
- **The Rotor Gauntlet is the master rotor.** At the wheel, Z and K turn
  the lock in xw and zw (`Rotor.quarter`, the gadget's own math). zw never
  changes the door's cell (it spins the door room like a turntable); xw
  always docks the cell that was under her.
- **Design R1** (the math audit and the design study, 2026-12-14):
  - **The ward pin (D)** is on her start cell's own east face. It slides
    out only when that cell is behind the door with that face toward her:
    Z K K, the one state of 24 where this is true.
  - **The bead pin (F)** is in the gold cell (-z). The keyway holds a
    Lure's bead in the slice it was thrown in, and the pin stands at the
    bead's section radius, r = sqrt(R^2 - (w - w0)^2), in the pin's slice
    (w 4.0). It sets at the gauge's mark (0.96 m), from w 3.28 or 4.72. A
    throw from the wrong slice stands it too high or too low.
  - **The vault** is +w, her start cell's opposite: the one cell no door of
    hers can open on. It opens when it is turned under her feet with the
    gold cell at the door, and both pins set. Its coffer rises from her
    floor.
  - **One stick of chalk.** An unchalked pin drops when its cell turns
    away. The two pins' states differ, so she must chalk one.
  - **The minimum** is 7 turns, 1 chalk and 1 throw: Z K K, chalk the ward
    pin, K K K Z, then the Lure. Turning alone never opens the vault (a
    seeded 300-turn random walk in the bot test), and nothing traps her:
    quarter turns cycle, and the lock gives each bead back.
  - Not built yet: the four note pillars as a second readout, and a K
    wheel in the door room (design O5).
- **Legibility** (the maintainer's playtest, 2026-12-15: "I can't figure
  out what to do at all"). Hard means reasoning, not unknown rules:
  - The plate shows the operators as well as the state: two engraved
    rings, Z and K, that cross at her place and the far place, with arrows
    the way each turn sends a cell. A unit test proves the rings are the
    turns.
  - Only the three cells that matter are bright (silver, gold, oxblood),
    with a legend; the other five are stone tones.
  - The bead rides her slice while the keyway holds it, so the pin rises
    and falls as she shifts. The keyway's plaque shows the bead as a
    3-4-5 triangle (R 1.2, 0.96, 0.72): she can find the mark by feel or
    by calculation.
  - The objective's third line says what the lock's state means. Like the
    notices, this is a description, not a hint.
  - The ward plate is at eye height beside the door, and glows.
- **Second playtest** (2026-12-15): "still difficult to figure out how to
  get back if not taking the perfect path".
  - **The figure** (`levels/tesseract_model.gd`): the lock drawn the usual
    way, its 16 corners seen from a 4D eye on the w axis, so her place is
    the small cube in the middle and the far place the big cube round it.
    Each turn animates the true rotation; a unit test proves it lands on
    the lock's next state (mutation-checked). It carries no words: a teal
    light (her lens's color) burns at the centre of the middle cube, and
    the room behind her door is drawn as the arm out of that cube's east
    face, its edges in the door's color.
  - **The brake:** F at the wheel runs the lock back to rest. Chalked pins
    stay; others drop by the usual rules.
  - **Lighter hints:** no plaque and no numbers. While gold is behind the
    door, its holder shows a ghost bead at its foot and a ghost pin at its
    ring: use a bead, but not where in w. No notice says to shift.
  - **The ward is a bolt,** and chalk freezes it.
  - **No brass that stays:** each room's frame takes the color of the cell
    in it, so the room visibly becomes the new cell. The gold holder rides
    with the gold cell.
- **The reveal** (the maintainer asked for "a bigger dramatic reveal").
  The vault is her own room once it is turned in, so what it holds hangs
  there, in a slice she is not in: the Bell's tongue. Its ball is a 4D
  ball, like the Lure's bead, so it swells and shrinks as it sways through
  w. The coffer rises and opens on a brass tag in Marenne's hand, "FOUR
  NOTES." When she shifts into the tongue's slice (or after 9 s), it tolls
  once, and the trial ends: two of the lock's four tumblers are set.
- **Architecture** (`levels/strongroom_dressing.gd`): the places are brass
  and iron, the cells stone and inlay. Each room is drawn as a cube of the
  lock: brass posts on its vertical edges, brass beams on its top edges,
  stone ribs across the ceiling, and a cog boss where they cross. The cogs
  turn with every turn of the lock, and the master rotor's shaft climbs the
  west wall to them. The Keep's masonry (plinth, cornice, a doorway with a
  pointed hood and the lock's emblem in its tympanum) and sparse decay
  (webs, a cracked flag, fallen chips, wall candles with soot) make it a
  place under the Keep. The tongue hangs from the vault's ceiling cog.
- **Canon** (proposed, 2026-12-15): the strongroom joins the story in
  CHP-3, the first interlude: after the Index, Alis follows the Heart down
  to the lock, sets two tumblers, and sees what the Bell is missing. Until
  then it stays a trial (no save, no plate).
- In `main.gd` the trial costs 10 lines. To keep `main.gd` under its cap,
  `_build_unwritten_approach` (21 lines, used only by the Ward) moves to
  `levels/ward.gd`.

## Consequences
- The lock can change or go without touching a chapter. If it is not fun,
  the arc bends before chapters 4 to 6 rely on it.
- The full lock (CHP-9) keeps `TesseractLock`, and the property tests prove
  that it is a true tesseract under every turn. The rooms and tumblers
  grow from the trial.
- A trial is a second kind of stage. Later stages (the interludes, chapters
  4 to 6) still need a cheaper way to add a stage to `main.gd`; that is
  CHP-3's first job.
- The trial's look is a second pass: the architecture is in, but the
  inlays are still flat and the coffer is plain boxes. A full art pass
  (spec 019's per-place deep dive) waits for the maintainer's verdict.
- The cell moves instantly when the lock turns. An honest animation of a
  turn in progress (a cell between two places) is not built. The full lock
  (CHP-9) can grow past 24 states with a third plane or more tumblers.
