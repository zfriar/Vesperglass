# Prove a route with the traversal bots

Spec: [005 Traversal](../specs/005-traversal.md), LD-7 · ADR: [0003](../adr/0003-prove-traversal-with-input-bots.md)

### 1. Write the requirement
Add or extend a `TRV-` row in `specs/005-traversal.md`, with `tests/traversal_test.gd`
as its evidence and status `proposed`.

### 2. Check the geometry first
In `_check_route_geometry`, add the route's surfaces by block name. Each gap must
stay within 80% of the flat jump reach. Consecutive surfaces must share at
least 0.4 of `w`, unless the crossing is a deliberate mid-air shift that you
log.

### 3. Drive it with inputs only
Write `_test_<route>()` using `_walk_to`, `_jump_to` (with `midair_w` for mid-air
shifts), `_shift_to` and `_wait_for`. Never set `position` or `current_w` on a
route. Log the time with `_log_time`.

### 4. Cover falling and shifting
Add the route's standing points to `_test_shift_sweeps_never_trap` (the hub)
or `_test_chapter_sweeps_never_trap` (Levels One to Three). Add a fall case
too: a fall must return Alis to a checkpoint or restart, and never softlock. A standing point's
footing must hold in every slice: on a perch with its own band, a sweep drops
her and rightly cannot shift back.

### 5. Run it
```sh
godot --headless --fixed-fps 60 --path . --script tests/traversal_test.gd
TRACE_JUMP=1 ...   # per-frame trace of jumps when one misses
```
The per-step invariant fails if any block is solid inside the player.

### 6. Make sure it can fail
Break the route on purpose (widen a gap, move a band) and confirm the test fails.

### 7. Record
Mark the row `verified` and run `make test`. Commit the route, its test and the
spec row together in one commit.
