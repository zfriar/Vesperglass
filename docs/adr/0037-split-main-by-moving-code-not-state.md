# ADR 0037: Split main.gd by moving code, not state

- **Status:** accepted (2026-12-11; the maintainer can change it)
- **Date:** 2026-12-11
- **Specs:** 021 (SPL-1 to SPL-7), 020 (SHIP-12)

## Context
`main.gd` is 10,797 lines, with 264 member variables that the whole game
reads and writes. A chapter's build code sets values that the update code
reads every frame: blocks, gates, pickups and checkpoints. The tests and
the bots read many of these variables by name (`demo.seals_collected`,
`level.pause_menu`). Some read hundreds.

## Options considered
1. **Move code, keep the state in `main.gd`.** Builders and systems are
   `RefCounted` classes that hold `main` and read and write its variables,
   as the 18 builders in `levels/` do now. The tests do not change.
2. **Move the state too.** Each chapter is a node that owns its variables,
   and `main.gd` keeps only the shared game. This is better in the long
   term, but every test that reads a chapter's variable through `main`
   changes, and every update function that touches two chapters' state
   must change. Each move would also change behavior risk.
3. **Do not split.** The file keeps growing with each chapter of the arc
   (SHIP-11: four more chapters).

## Decision
Option 1, in the order of spec 021.
- Each PR moves code and changes nothing else. Its proof is the unchanged
  tests, the same bot routes and the same captures.
- The state stays in `main.gd` for now. When the arc's new chapters are
  built (SHIP-11), each one starts as its own node with its own state
  (option 2 for new code). The old chapters move to that form only if a
  later need asks for it.

## Consequences
- `main.gd` gets smaller and easier to read. The coupling stays, but it is
  in one place: `main.` in a builder marks each use of shared state.
- A builder can only be unit-tested with a `main` to hold. The bots and the
  smoke tests stay the proof.
- The new chapters of the arc do not grow `main.gd`.
