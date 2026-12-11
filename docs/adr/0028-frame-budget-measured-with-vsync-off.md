# ADR 0028: The frame budget is the wall-clock p95, measured with vsync really off

- **Status:** accepted
- **Date:** 2026-12-10
- **Specs:** 020 (SHIP-10), 010 (PRO-7), 007

## Context
`tools/profile.gd` turns vsync off in Godot. On the reference laptop's
Wayland desktop that did not apply: views sat at 16.7 ms, a covered window
was throttled to one frame a second, and a GPU held at 60 fps clocks down,
so even its own times read high (12 ms with vsync, 7 ms without, at the same
view). Godot's `TIME_PROCESS` monitor is updated about once a second and
includes the vsync wait, so it cannot give a per-frame CPU time. Run-to-run
drift from heat is 2-4 ms (PRO-7 findings).

## Decision
1. `make profile` runs under X11 with Mesa's `vblank_mode=0`. A view whose
   average stays at 16.7 ms shows that vsync is still on.
2. The budget is the **wall-clock p95 at or under 16.7 ms**, in every level,
   at the Prologue's four views and four busy views per chapter (named in
   `tools/capture.gd`). The GPU time is shown to find the cause only.
3. A change is judged by a **paired A/B** in one process (`--ab`), which pairs
   the GPU time and the wall-clock time, not by a run before and a run after.
4. The budget must hold when the laptop is warm, not only when it is cool.

## Consequences
- Older absolute numbers (PRO-7, PERF-2) may be too high; their paired
  differences stand.
- A view bound by the CPU (the Saltbreak) and one bound by the GPU (the Chart
  Hall) need different fixes; the A/B shows which.
- On another desktop the method may need another switch; the pinned-average
  check tells you when.
