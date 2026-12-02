# 001 Vertical slice: the Prologue

Goal: the Prologue (including the optional Orrery Wing) is a verified,
playable vertical slice on Godot 4.7, Compatibility renderer.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| VS-1 | `make test` passes with zero errors and zero warnings. | `make test` (fails on `ERROR:`/`WARNING:`) | verified |
| VS-2 | Title and all four game scenes boot headless and windowed with a clean console. | `make test` boots; windowed boot log | verified |
| VS-3 | `make shots` produces the full shot set listed in LOOK-1. | `make shots` | verified |
| VS-4 | Prologue critical path and Orrery Wing are proven completable by automated tests. | TRV-* | verified |
| VS-5 | Levels 1-3 smoke paths do not regress. | `tests/demo_smoke.gd` | verified |
| VS-6 | Audio reviewed in a real (non-headless) run; performance numbers recorded. | AUD-*, PERF-* | partial: perf recorded, no clipping; a human listening pass is still needed |
| VS-7 | `HANDOFF.md` records what was verified, changed and why, risks, and next steps. | review | verified |
Constraints: art and audio stay original and procedural; generators in `tools/`
are the source of truth (`make art`); small commits with tests passing at each.
