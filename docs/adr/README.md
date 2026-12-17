# Architecture decision records

One record per significant decision: what we decided, why, and what it costs.
After acceptance, a record changes only for two reasons: to mark it
superseded, or to keep a name current (a renamed character, file or
function). A note says so. A changed mind is a new record that supersedes the old one.

| ADR | Decision | Status |
| --- | --- | --- |
| [0001](0001-spec-driven-elephant-goldfish.md) | Spec-driven development with elephant/goldfish memory | accepted |
| [0002](0002-compatibility-renderer.md) | Stay on the Compatibility renderer; raise the per-object light cap to 16 | accepted (the cap: superseded by 0051) |
| [0003](0003-prove-traversal-with-input-bots.md) | Prove levels completable with input-driven bots, not teleports | accepted |
| [0004](0004-master-limiter.md) | A hard limiter on the master bus | accepted |
| [0005](0005-prologue-hub.md) | Rebuild the Prologue as a compact hub; the Orrery is required | accepted |
| [0006](0006-level-graph-as-data.md) | Author levels as room graphs in data, proven before geometry | accepted |
| [0007](0007-orrery-return-fold.md) | The awakened Orrery opens a return fold to the balcony | accepted |
| [0008](0008-belief-warden.md) | The Lamplighter hunts by belief over w, planned by value iteration | accepted |
| [0009](0009-feature-branches-and-local-gates.md) | Feature branches, squash-merged, gated by local hooks that run what CI runs | accepted |
| [0010](0010-candle-clusters.md) | One key light per cluster of candles | accepted |
| [0011](0011-stone-shader-per-block-variation.md) | A stone shader that varies every block, not every tile | accepted |
| [0012](0012-level-stone-kits.md) | One stone family, a different look per level | accepted |
| [0013](0013-procedural-ornate-fittings.md) | Ornate fittings from two procedural tools, lathe and sweep | accepted |
| [0014](0014-procedural-gloved-hands.md) | Gloved hands from the fittings' tools, with a leather PBR set | accepted |
| [0015](0015-desktop-only.md) | Desktop only; no browser build | accepted |
| [0016](0016-renderer-spike-keep-compatibility.md) | Renderer spike: keep Compatibility on the reference iGPU | accepted |
| [0017](0017-protagonist-alis-coxwell.md) | The protagonist is Alis Coxwell | accepted |
| [0018](0018-ward-as-hub-with-a-watch.md) | Level One is a hub with a watch in the world's slice; adversaries rise each chapter | accepted |
| [0019](0019-wrack-kites-search-in-four-dimensions.md) | The Wrack Kites search with A* over x, y, z and w; a watcher notices before it takes; mark, then catch | accepted |
| [0020](0020-levels-are-enclosed-buildings.md) | Levels are buildings: a tested roof rule, solid vaults built as meshes, enamel framed by name | accepted |
| [0021](0021-save-the-chapter-first.md) | Save the chapter first; CONTINUE starts it | accepted |
| [0022](0022-checkpoints-save-a-snapshot.md) | A checkpoint saves a snapshot of the chapter, found by reflection | accepted |
| [0023](0023-release-builds-boot-before-they-ship.md) | Release builds are exported by CI and boot every chapter before they ship | accepted |
| [0024](0024-the-arc-memory-three-endings.md) | The arc: seven chapters, Marenne the client, memory, three endings, no weapons | accepted |
| [0025](0025-the-entrance-through-the-clerestory.md) | Alis enters through the clerestory roof, not a door | accepted |
| [0026](0026-the-phase-baffle-keeps-its-side-channel.md) | The Ward's phase baffle keeps its side channel | accepted |
| [0027](0027-dev-tools-on-python-3-12.md) | The Python dev tools need Python 3.12; floors follow the newest releases | accepted |
| [0028](0028-frame-budget-measured-with-vsync-off.md) | The frame budget is the wall-clock p95, measured with vsync really off | accepted |
| [0029](0029-the-chart-halls-light-budget.md) | The Chart Hall's light budget | proposed |
| [0030](0030-release-channels-and-signing.md) | Where builds are published, and whether they are signed | proposed |
| [0031](0031-the-hubs-restart-point.md) | A fall returns her to the checkpoint and keeps her progress; R restarts from the checkpoint | built, waiting for the maintainer |
| [0032](0032-a-pull-toward-the-orrery-wing.md) | A pull toward the Orrery Wing before the Heart | proposed |
| [0033](0033-orrery-difficulty.md) | The Orrery's difficulty | proposed |
| [0034](0034-level-three-spawn-is-safe.md) | Level Three's spawn is safe until she moves | accepted |
| [0035](0035-chapter-select-keeps-the-save.md) | A chapter played again keeps the save | accepted |
| [0036](0036-controls-are-actions.md) | Every control is an action, registered in code | accepted |
| [0037](0037-split-main-by-moving-code-not-state.md) | Split main.gd by moving code, not state | accepted |
| [0038](0038-decay-in-the-shader-not-the-tile.md) | Decay comes from the shader, not from the tile | accepted |
| [0039](0039-an-index-sighting-returns-to-a-latch.md) | An Index sighting returns her to a latch | accepted, built |
| [0040](0040-ghosts-are-one-teal-family.md) | Off-slice ghosts are one teal family | accepted, built |
| [0041](0041-the-floor-is-third.md) | The Chart Hall floor sits third in the hierarchy | accepted, built |
| [0042](0042-clues-are-diagrams.md) | In-world clues are diagrams; numbers go in the field log | accepted, built for the cradles |
| [0043](0043-one-site-plan.md) | The keep has one real site plan | accepted, partly built |
| [0044](0044-sea-fortress-walls.md) | Outer walls look like a sea fortress's | accepted, partly built |
| [0045](0045-slice-platforms-show-supports.md) | Slice platforms show what holds them, with a few exceptions | accepted, not built |
| [0046](0046-the-index-is-a-crypt-under-the-rock.md) | The Drowned Index is a crypt under the rock | accepted, not built |
| [0047](0047-saltbreak-outer-stair-treads.md) | Saltbreak's outer stair gets treads over a ramp | proposed |
| [0048](0048-saltbreak-frames-sheds-or-ruins.md) | The Saltbreak's frames are a ruined gallery, with torn roof in two bays | proposed |
| [0049](0049-slice-platform-supports.md) | A floating slice platform hangs from chains or sits on a corbel, in its own w band | proposed |
| [0050](0050-decoration-counts-floor-and-targets.md) | Decoration counts are a floor today, with the richer counts as printed targets | accepted |
| [0051](0051-light-cap-48-and-audit-in-ci.md) | Light cap 48, and the light audit fails the tests | accepted |
| [0052](0052-the-strongroom-prototype-is-a-trial.md) | The strongroom prototype is a trial, not a chapter | accepted; staging superseded by 0053 |
| [0053](0053-the-strongroom-joins-the-campaign.md) | The strongroom joins the campaign as an interlude after the Index | accepted |

Template: copy [0000-template.md](0000-template.md).
