# 007 Performance

Reference machine: Intel Raptor Lake integrated GPU (Mesa, OpenGL 4.6),
1280x720, Compatibility renderer, MSAA 2x.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| PERF-1 | Frame time is measured and recorded for the Keep gallery and the Orrery chamber (tesseract rods, chamber lights). | `tools/profile.gd`, `HANDOFF.md` | proposed |
| PERF-2 | 60 fps (<= 16.7 ms average, vsync off) at both viewpoints on the reference machine, or the cheapest fixes are applied and the remainder documented. | `tools/profile.gd` | proposed |
