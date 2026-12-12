# Engrave a clue: diagrams in the world, numbers in the field log

Spec: [018 Full-length chapters](../specs/018-full-length-chapters.md) · ADR: [0042](../adr/0042-clues-are-diagrams.md)

Use this guide when a puzzle needs a clue. A clue is an object of the
keep: an engraved plate, a chart, a mark on the floor. It shows a
diagram that she can read up close. It has no floating text and no words
that give the answer. The exact values go in the field log, as a note
that Alis copies when she reaches the object.

### 1. Keep the numbers in data
Put the puzzle's numbers in constants, not only in the text: for a rotor
cradle, the pivot, the start offset and the solved offset (for example
`GALLERY_PIVOT`, `GALLERY_START`, `GALLERY_WANT`). The diagram is drawn
from these numbers, so it cannot disagree with the puzzle.

Check the solved offset with the real code. A quarter turn keeps length
(see [the math](the-math.md)), so not every point can be reached. Run the
turns with `Rotor.quarter` and use the result. The Fold step's text said
"5 east, 4 north", but the true goal is also 2 far.

### 2. Know the compass
In this game +x is east and **+z is north** (`GALLERY_START` z -5 is
"5 south"). The first plate drew the bridge on the wrong side, because it
assumed Godot's -z forward. Draw from the data and test the direction.

### 3. Engrave it
For a cradle, pass the solved offset to `_add_block_cradle(..., want,
edges)`. A nonzero `want` makes `Gadgets._engrave_cradle_plate` build a
lectern with a plan:
- a brass stud at the pivot and a brass bar to where the block hangs;
- verdigris dashes to where it is wanted;
- a ring at either end if that point is in another slice (w is not 0);
- a quarter arc between them, the short way;
- optional brass lines for edges (x offsets from the pivot).

The plan is fitted to the plate. Seen from the west, north is to the right.

### 4. Copy the numbers to the field log
The cradle's text becomes its note. `Gadgets._read_cradle_plates` runs
each frame: when she comes into reach, the note goes to the end of the
field log (so the 40-entry cap does not drop it), and a one-line notice
says that Alis copied it.

### 5. Prove it
In `tests/demo_smoke.gd`:
- no Label3D with the clue's words is near the object;
- the hang bar points where the block hangs (a dot product above 0.95);
- the goal is reachable by quarter turns;
- reaching the object puts the note in the field log.

Then mirror the bar on purpose. Both plates must fail. Capture the plate
up close (`index_gallery_plate`, `index_fold_plate`) and make a contact
sheet.

### 6. Ask the playtest question
A diagram is a guess about what players can read. Put the question in
HANDOFF.md: can they solve it with the field log closed?
