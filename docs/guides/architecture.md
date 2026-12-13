# How the game works

This is a map of the Godot project for anyone who will change it. It shows
what runs when, where the fourth dimension lives in the code, and how the
warden thinks. Each box names the script to open.

## From title to heist

```mermaid
flowchart TD
    T["title_screen.tscn<br/><small>title_screen.gd</small>"] -- Begin Heist --> M["main.tscn<br/><small>main.gd</small>"]
    M --> E["_build_environment<br/><small>sky, moon, fog, glow</small>"]
    M --> L["_build_level"]
    L --> C["PrologueChapter<br/><small>levels/prologue.gd</small>"]
    C --> H["HubBuilder<br/><small>levels/hub_builder.gd</small>"]
    H --> G[("PrologueHub<br/><small>levels/prologue_hub.gd<br/>rooms + links</small>")]
    L --> W["Warden<br/><small>agents/warden.gd</small>"]
    M --> P["_build_player, _build_camera"]
    M --> U["_build_hud<br/><small>Seamfinder lens, TacticalMap</small>"]
    M --> A["AudioDirector<br/><small>audio_director.gd</small>"]
```

`main.gd` owns the run. The Prologue's code is in `levels/prologue.gd`, and its
rooms are data, not code: `PrologueHub` lists every room and link, and
`HubBuilder` turns that graph into floors, walls, doorways, stairs and lights. The same graph drives the traversal bots and
`tests/level_graph_test.gd` ([ADR 0006](../adr/0006-level-graph-as-data.md)).

The chapters after the Prologue are scenes of their own (`level_one.tscn`,
`level_two.tscn`, `level_three.tscn`), and each runs the same `main.gd` with a
different `campaign_stage`. Winning one and pressing Enter loads the next. Their
code is in `levels/ward.gd`, `levels/saltbreak.gd` and `levels/index.gd`. The
Ward's shell also comes from a room graph (`WardHub`, through `HubBuilder`);
the Saltbreak is built by hand, and the Index's halls come from
`levels/index_nave.gd`. `TOOLS_BY_STAGE` says which
tools each has earned (spec 013), and the tools are in `gadgets.gd`.

`main.gd` keeps the state of the run. The chapter files, `gadgets.gd`,
`hud.gd`, `progress.gd` and `levels/props.gd` are `RefCounted` classes that
hold `main` and read and write its variables
([ADR 0037](../adr/0037-split-main-by-moving-code-not-state.md)).

## Where the fourth dimension lives

Every piece of 4D architecture is a `SliceBlock` (`slice_block.gd`): an ordinary
3D shape with a range in `w`, `[w_min, w_max]`. Together that is a 4D
hyperrectangle. Alis has a position in `w` too, with a small thickness. A
block is **solid** where the two ranges overlap, and a **ghost** everywhere else.

```mermaid
flowchart TD
    Q["Q / E pressed"] --> CW["current_w changes<br/><small>main.gd _physics_process</small>"]
    CW --> S["_sync_slice_objects"]
    S --> B{"block.w_intersects(<br/>current_w, half_width)?"}
    B -- yes --> SOL["Solid: mesh shown,<br/>collision on"]
    B -- no --> GH["Ghost: teal glass,<br/>collision off"]
    GH --> PR["Prism (G) and reticle<br/>read the ghost's w-band"]
```

Blocks can also move. A tide stone drifts through `w` over time. A slanted
span changes its position as `w` changes, and carries Alis with it
(`SliceBlock.step_motion`). The C++ track teaches the same model from scratch
in [lessons 01 to 05](../prototype/cpp-console/LEARNING.md).

## One physics frame

```mermaid
sequenceDiagram
    participant In as Input
    participant Main as main.gd
    participant Blocks as SliceBlocks
    participant Ward as Warden
    In->>Main: move, jump, Q/E
    Main->>Main: move Alis, step current_w
    Main->>Blocks: update_slice(current_w)
    Main->>Main: hub gates, checkpoints, story beats
    Main->>Ward: tick(delta, Alis's position, w, shifting?)
    Ward-->>Main: caught?
    Main->>Main: fold back to the checkpoint if caught
```

## How the Lamplighter thinks

The warden never reads Alis's position. It keeps a belief and acts on it
([ADR 0008](../adr/0008-belief-warden.md)).

```mermaid
flowchart TD
    subgraph Senses
        SEE["Lantern cone<br/>+ line of sight<br/>+ same w-band"]
        HEAR["Seam hum<br/>within 7 m, 11 m shifting"]
    end
    SEE --> OBS["observe: reweight"]
    HEAR --> OBS
    PRED["predict: every guess drifts"] --> OBS
    OBS --> RES["resample when<br/>weights collapse"]
    RES --> BEL[("ParticleBelief<br/>guesses of (x, z, w)")]
    BEL --> PRED
    BEL -- "mass per room" --> VI["PatrolPlanner<br/>value iteration"]
    VI --> MOVE["walk to the best room"]
    BEL -- "most likely w" --> TUNE["retune the lantern"]
```

The math behind each box, and the lesson that teaches it, is in
[The math of Vesperglass](the-math.md).

Level Three's Index Wardens are simpler and do not reason. Each one walks a
fixed route or holds a post. It sees along its cone, and only in its own band
of `w` (`_update_index_guards` in `main.gd`). The Hypersphere Lure turns those whose
slice its section reaches.

## How a change gets in

```mermaid
flowchart TD
    SPEC["Spec row<br/><small>specs/</small>"] --> BUILD["Build"]
    BUILD --> COMMIT{"pre-commit<br/>leak scan +<br/>affected checks"}
    COMMIT --> PUSH{"pre-push<br/>make ci"}
    PUSH --> PR["Pull request<br/>CI: godot, cpp,<br/>python, leaks"]
    PR --> MERGE["Squash merge<br/>to main"]
    MERGE --> PAGES["Pages: docs site"]
```

Every step is described in [CONTRIBUTING](../CONTRIBUTING.md) and
[ADR 0009](../adr/0009-feature-branches-and-local-gates.md).
