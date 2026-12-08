# ADR 0019: The Wrack Kites search in four dimensions, and a watcher notices before it takes

- **Status:** accepted
- **Date:** 2026-12-07
- **Specs:** 017 (SIX-3, SIX-4, SIX-13, SIX-14), 015 (adversaries rise), LD-11

## Context
Six reviewers read Level One, each through one lens (spec 017). Two findings
were about the adversaries. First, the Night Watch took Alis on the frame it
saw her. A player could not read it, and it was less clever than the
Prologue's Lamplighter. Second, Level Two had no adversary. It was shorter
and easier than Level One, which breaks LD-11. The maintainer asked for
"new types of monsters that fly and maybe use A* or another rapid search".

## Decision
1. **A watcher notices before it takes.** Each watchman and warden has a
   suspicion from 0 to 1. It fills while the watcher sees Alis and drains
   when it does not. It fills faster when she is near, and three times faster
   while she shifts in its sight: a shift is a flash. The lantern turns amber
   as suspicion rises. At half, the watcher calls the others near it. They
   walk to the point where it saw her. Notice times fall in each chapter
   (Level One 0.45 s, Level Two 0.4 s, Level Three 0.3 s).
2. **The Wrack Kites fly, and they plan in four dimensions.**
   `agents/flight_graph.gd` extends `AStar3D`. It is a coarse grid over x, y,
   z and w. Godot stores only the 3D position of each point, so the graph
   keeps each point's w in a table. The cost and the estimate add
   `3 x |dw|` to the 3D distance. The search then plans through the slices,
   and it prefers a detour in the air to a long shift. The estimate is the
   same metric as the cost, so A* stays optimal.
3. **A kite knows only what it saw.** `agents/wrack_kite.gd` keeps a particle
   belief (`ParticleBelief`, ADR 0008). A sighting and an empty sounding
   (`observe_unseen_disc`) change the weights. The kite flies to the belief's
   peak, not to Alis. It sees only in its own band of w. A roof hides her,
   because its sight is a ray. On patrol it sweeps its range in w. It shifts
   at 0.6 w a second; she shifts at 4.2.
4. **Mark, then catch (the maintainer's choice).** A kite tells the player
   before it sounds: for 1 s the line pays out, a shadow grows on the deck
   and a ring sounds. The first hit marks her for 10 s and calls the causeway's
   watch. A second hit while she is marked takes her back to her checkpoint,
   and an unsecured wick goes back to the cistern.
5. **Agents emit, the chapter decides.** A kite only reports
   `sounded(at, hit)`. `main.gd` decides what a hit costs. A later chapter can
   change the stakes without changing the kite.

## Consequences
- Level Two has a new verb: take cover. The tide isle has a shelter and the
  beacon deck has a lean-to. The bot waits under the lean-to for the keeper's
  back.
- Every test that staged a sighting in one frame now steps over time.
- The flight grid is built when the chapter loads. Only blocks tall enough to
  meet a kite are tested, so the build stays short.
- The dodge test models a player: 0.4 s to react, then a real shift. It fails
  if the telegraph is removed.
