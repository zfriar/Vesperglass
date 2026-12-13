# Move code out of main.gd

Spec: [021 Split main.gd](../specs/021-split-main.md) · ADR: [0037](../adr/0037-split-main-by-moving-code-not-state.md)

Use this guide to move a part of `main.gd` (a chapter, a kit, a system) into
its own file without a change in behavior. Every move in spec 021 used these
steps: `progress.gd`, `hud.gd`, `levels/props.gd`, the four chapters and
`gadgets.gd`.

### 1. Find the runs
List the functions with their line numbers and lengths. Find the runs of
functions that belong to the part. A part can have more than one run (the
gadgets had six). Keep these in `main.gd`:
- a function that other parts also use (`_set_block_band`, the tool panel);
- every `var`, `const` and `signal` (ADR 0037: the state stays).

Look in each run for words that change meaning in a new file:
- `self` (it was the chapter node; in the new file it must be `main`);
- `await`, `$Node` paths and `super`;
- Node methods called without an object (`get_world_3d()`,
  `is_ancestor_of()`, `add_child()`): they need `main.` in front.

### 2. Lift the state out of the run
Move every declaration in the run (with the comment lines above it, and all
of its lines if it is a multi-line `const`) to just above the run. GDScript
members do not depend on their order. Check that the lift only reordered:
the sorted lines of `main.gd` must be the same before and after.

### 3. Move the run
Make the new file a `RefCounted` class that holds `main`:

```gdscript
class_name WardChapter
extends RefCounted

const Main := preload("res://main.gd")

var main: Main


func _init(owner: Main) -> void:
	main = owner
```

Type `main` as `Main`, not `Node3D`. Then `var x := main.something` still
infers its type, and the moved code needs no new annotations.

Put `main.` before every name the run uses that is a member of `main.gd`.
Do not put it before:
- a local variable or parameter;
- a function that moved with the run;
- text in a string or a comment.

If you move more than one run into the same file, move the bottom run
first, so the line numbers of the runs above stay correct. After the last
run, remove `main.` from calls to functions that the new file now has.

### 4. Keep the callers
For each moved function that code outside the run calls (`main.gd`,
`levels/`, `progress.gd`, `hud.gd`, the tests and the tools), add a
forwarder in `main.gd` with the same signature and defaults:

```gdscript
var ward_chapter: WardChapter:
	get:
		if _ward_chapter == null:
			_ward_chapter = WardChapter.new(self)
		return _ward_chapter
var _ward_chapter: WardChapter


func ward_room_at(at: Vector3) -> String:
	return ward_chapter.ward_room_at(at)
```

Search for callables too (`connect(main._on_x)`), not only for calls with
`(`. Then no test and no caller changes.

### 5. Prove it is the same code
- Parse both files:
  `godot --headless --path . --check-only --script <file>`. Run
  `godot --headless --path . --import` first if the class is new.
- Remove every `main.` from the new file and compare it with the lifted run.
  The only differences can be `self` becoming `main`.
- For each name that the new file declares as a local, make sure it never
  has `main.` in front.

### 6. Prove it plays and looks the same
- `make test` passes.
- **SPL-2:** the traversal's `LD-9` lines (beats and bot time for each
  route) are the same as on `main`. Run the traversal script directly:
  `make test` filters those lines out. The bots run at a fixed 60 fps, so
  the numbers do not change with CPU load.
- **SPL-3:** capture the part's views on the branch and on a `main` worktree
  (`git worktree add`), **twice on each side**
  (`tools/capture.gd -- --out=shots/<name> --only=<views>`; `--out` is
  relative to the project). Compare the best branch-vs-main pair with the
  main-vs-main pair. Some views (wardens, dust) move up to 5% between two
  runs of the same code, so one run on each side is not enough.
- If a view stays over the noise, capture only that view 4 to 6 more times
  on each side before you look for a cause. A view can have two states: in
  `hub_warden`, a light reaches a block on some runs only, on `main` too.
  Two runs of `main` can agree by chance and make the noise look small.
  Compare a small region of the view (its mean brightness) across all the
  runs: if both sides show the same states, the move did not cause it.

### 7. Prove the tests reach the moved code
Break one moved function (`return` at its top) and run the test that should
fail. If you filter the traversal (`TRAVERSAL_ONLY`), run the filter once
without the break first: some tests need the whole-chapter runs before
them, and fail without them.

### 8. Record
Mark the spec 021 row, update the line count in HANDOFF item 8, and give the
evidence in the PR: the byte diff, the beats, the capture table and the
mutation.
