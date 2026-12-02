# 007 Performance

Reference machine: Intel Raptor Lake integrated GPU (Mesa, OpenGL 4.6),
1280x720, Compatibility renderer, MSAA 2x.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| PERF-1 | Frame time is measured and recorded for the Keep gallery and the Orrery chamber (tesseract rods, chamber lights). | `tools/profile.gd`, `HANDOFF.md` | verified |
| PERF-2 | 60 fps (<= 16.7 ms average, vsync off) at both viewpoints on the reference machine, or the cheapest fixes are applied and the remainder documented. | `tools/profile.gd` | verified |

## Reference run (2026-12-01)

Mesa Intel Graphics (RPL-U iGPU), Compatibility renderer, 1280x720 window,
vsync off, 600 frames after 120 warm-up frames (`make profile`).

| Viewpoint | avg ms | p95 ms | max ms | fps | draw calls |
| --- | --- | --- | --- | --- | --- |
| Keep gallery (spawn, looking down the hall) | 9.3 | 13.4 | 18.5 | 108 | 2936 |
| Orrery chamber | 5.6 | 8.2 | 10.5 | 179 | 222 |

Both meet 60 fps on average. The gallery's p95 is within 3.3 ms of the budget
and its draw-call count is the risk: every trim strip, candle and prop is its
own mesh. The cheapest next fix is to merge static decoration per material
(one MeshInstance per material per room) before adding more props.
