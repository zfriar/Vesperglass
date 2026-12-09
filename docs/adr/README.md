# Architecture decision records

One record per significant decision: what we decided, why, and what it costs.
After acceptance, a record changes only for two reasons: to mark it
superseded, or to keep a name current (a renamed character, file or
function). A note says so. A changed mind is a new record that supersedes the old one.

| ADR | Decision | Status |
| --- | --- | --- |
| [0001](0001-spec-driven-elephant-goldfish.md) | Spec-driven development with elephant/goldfish memory | accepted |
| [0002](0002-compatibility-renderer.md) | Stay on the Compatibility renderer; raise the per-object light cap to 16 | accepted |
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

Template: copy [0000-template.md](0000-template.md).
