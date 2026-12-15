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
- **Two rooms, eight cells.** The rooms are the lock's places -w (the cell
  she stands in) and +x (behind its door). They never move. A turn changes
  which cell each room is: its floor mosaic and the lock-state plate show
  it. Only the keyway (-z) and the vault (+z) are furnished.
- **The Rotor Gauntlet is the master rotor.** At the wheel, Z and K turn
  the lock in xw and zw (`Rotor.quarter`, the gadget's own math).
- **D's tumbler is the order.** zw then xw docks the keyway, and its pin
  rises. xw then zw turns the keyway under her own feet: her floor goes
  gold, and nothing is lost.
- **Chalk holds the pin.** A turn drops an unmarked pin. A chalked pin
  stays set, so the vault (xw twice from the keyway) opens.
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
- The trial's look is a first pass: flat inlay mosaics, plain cells. The
  art pass waits for the maintainer's verdict on the feel.
