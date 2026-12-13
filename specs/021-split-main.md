# 021 Split main.gd

**Ask (HANDOFF item 8, SHIP-12):** "Spec and ADR for splitting `main.gd`."
`main.gd` holds the shared game and every chapter's build code. It is the
place where every change happens, and the place where changes collide.

## What it is now (2026-12-11)

- 10,797 lines, 317 functions, 264 member variables.
- The largest parts:

  | Part | Functions | About |
  | --- | --- | --- |
  | HUD | `_build_hud` and its updates | 365 + 300 lines |
  | Player | `_build_player`, the hands | 226 lines |
  | Save | `_save_progress`, `restore_progress` and the fingerprint | 450 lines |
  | Ward | `_build_level_one`, `_dress_ward_district` and the rest | 900 lines |
  | Saltbreak | `_build_saltbreak`, `_dress_saltbreak`, `_build_tide_stair` | 1,100 lines |
  | Index | `_build_level_three` and the rest | 1,200 lines |
  | Prologue | `_build_level`, `_dress_keep`, `_build_orrery_wing`, `_build_parallax_annex` | 1,500 lines |

- 18 builders in `levels/` already show the pattern: a `RefCounted` class
  that holds `main` and builds into it (`HubBuilder`, `KeepVista`,
  `IndexNave`).

## Requirements

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| SPL-1 | Each move changes no behavior. The tests are not changed, except in the paths they name. | `make ci` on each PR | proposed |
| SPL-2 | The bots play the same route: each chapter's LD-9 beat count is the same, and the bot time is within 1 s. | traversal output before and after each PR | proposed |
| SPL-3 | The captures do not change past their own noise: the changed pixels in each view are under the noise of two identical runs (0.04-0.78% in the SHIP-10 look check). | `tools/capture.gd` before and after, for each chapter's views | proposed |
| SPL-4 | The HUD is `hud.gd`: its build, its updates and its panels. | line count; `_test_text_size`, HUD-1 to HUD-3 | verified (2026-12-11): 636 lines (10 functions) moved into `Hud`; `main.gd` keeps five forwarders (`_build_hud`, `_update_reticle`, `_make_panel_style`, `_update_objective_hud`, `_show_notice`). With `main.` taken out the moved code is byte-identical. `make test` passes; LD-9 beats are the same (SPL-2); the `--hud-only` captures differ from `main`'s by at most 0.094% of pixels (SPL-3). |
| SPL-5 | Each chapter's build and dressing is in `levels/<chapter>.gd`: `ward.gd`, `saltbreak.gd`, `index.gd` and `prologue.gd`. | line count | verified (2026-12-12): **`levels/prologue.gd` done**: 981 lines, 31 functions (the hub's build, the calibration gallery and its pit, the gallery's dressing and the static merges, the Parallax Annex, the Orrery Wing with its records and the tesseract orrery, the Lamplighter, the wards and the hub's update). Its declarations were already outside the functions, so none were lifted; `main.gd` keeps 15 forwarders. **`levels/index.gd` done**: 415 lines, 13 functions (the build, the five acts' set pieces, the dressing, the heart and Act Three updates). Its 42 member declarations were first lifted out of the block, into `main.gd` (ADR 0037); `main.gd` keeps five forwarders. **`levels/saltbreak.gd` done**: 1,061 lines, 33 functions in two blocks (the build and the Wrack Kites; the lamp walk to the dressing), 78 declarations lifted, `_set_block_band` kept in `main.gd` (it is generic, and `progress.gd` uses it), 13 forwarders. **`levels/ward.gd` done**: 501 lines, 16 functions (with the Saltbreak's skyline and the far keep, which the Ward's build owns), 21 declarations lifted, 10 forwarders. The rotor and the Lure stay in `main.gd`: they are gadgets that later chapters use. |
| SPL-6 | Save and restore (`capture_progress`, `restore_progress`, `progress_fingerprint`) are in `progress.gd`. | SHIP-1b tests | verified (2026-12-11): 259 lines moved into `Progress` (a `RefCounted` that holds `main`); `main.gd` keeps three one-line forwarders, so no test changed. With `main.` taken out, the moved code is byte-identical to the old block, except `self` -> `main`. `make test` passes; the LD-9 beat counts and bot times are the same as on `main` (SPL-2). |
| SPL-8 | Alis's tools and their drills are in `gadgets.gd`: the prism, the spool, the Anchor, the chalk, the rotor and its cradles, the Lure, the echo latches, and the drills that teach them. | line count; the gadget tests (GAD-1 to GAD-6) | verified (2026-12-11): 744 lines, 40 functions from six runs (moved bottom-first; 17 declarations lifted); 33 forwarders, because the chapters, the HUD, the save and the tests all use the tools. The tool panel and the goggle readouts stay with the HUD side of `main.gd`. |
| SPL-7 | `main.gd` is under 4,000 lines (SHIP-12), then under 3,000. | `wc -l main.gd` | partial (2026-12-12): 10,797 -> 6,003 lines after the four chapters, the HUD, the save, the prop kit and the gadgets. Under 4,000 needs the player and input code to move. |

## Order

One PR for each step. Each PR moves code without changing it, and each
leaves the game playable.

1. **`progress.gd`** (SPL-6). It is the smallest move. Its tests prove it
   at every checkpoint.
2. **`hud.gd`** (SPL-4). The HUD reads state and writes nothing back, so the
   seam is clean.
2b. **The prop kit** (candelabra, arches, windows, `_add_*`) into
   `levels/props.gd`. Every chapter uses it, so it moves before the chapters.
   Done (2026-12-11): 559 lines, 18 functions, with generated forwarders in
   `main.gd` (the builders in `levels/` call them through `main`). The kit's
   private material cache moved with it.
3. **The chapters,** one PR each (SPL-5): the Index, then the Saltbreak,
   then the Ward. Each is mostly build code that runs once.
4. **The Prologue** (SPL-5). It is last because of the corridor fixture
   (HANDOFF item 7). Its corridor branch moves with it, and is deleted when
   the fixture is retired.

## Out of scope

- **Moving state out of `main.gd`.** See ADR 0037. The 264 variables stay;
  the builders read and write them through `main`.
- **Changes in behavior.** A bug found during a move gets its own PR.
- **The three hub rooms built by hand** (the gallery, the annex, the Orrery).
  ADR 0006 says they should come from the room table. That changes how they
  are built, not only where the code is, so it is its own PR, with SPL-3's
  look check.
