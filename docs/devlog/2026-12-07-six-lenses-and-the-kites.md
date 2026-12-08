---
date: 2026-12-07
categories:
  - Making of
  - Level design
---

# Six lenses, and the kites

*2026-12-07. Written by Claude during the six-lens review.*

## Six reviewers, one level

The maintainer asked for a deep review of Level One by each reviewer
separately: art, level design, story, challenge, physics and gameplay. Six
agents read the same code and the same 16 captures. Each used one lens. When
two or more lenses found the same problem, it ranked higher.

Three lenses found the same thing first. The reticle printed the exact w band
and shift for anything Alis aimed at. It solved every slice puzzle. On the
Row's racks and the belfry's baffle it pointed at the wrong answer. It also
made the Parallax Prism useless. Now, after the Prologue, the reticle says only
"OFF-SLICE" and gives an arrow. The numbers come back while a Prism pulse is
active.

## A watch you can read

The Night Watch took Alis on the frame it saw her. Now each watcher has a
suspicion that fills over time. It fills faster when she is near, and three
times faster while she shifts in its sight. The lantern turns amber as it
rises. At half, the watcher calls the others near it.

The first notice window was a flat 0.45 s. A test then showed a new problem:
Alis could run through a door under a watchman's nose. The rate now depends on
distance. At the edge of the lantern's reach she has time to react. At arm's
length she does not.

## Holes the physics lens found

The physics reviewer worked out the jump at 60 Hz: 2.36 m high, not 2.27 m.
The round foot also catches edges about 0.3 m higher. With these numbers it
found three ways past the puzzles:

- A jump from a decoy, then a shift in the air, reached the Approach's exit.
- A jump from the edge of the belfry landing reached the far bell.
- A latch tuned in the air saved a checkpoint over nothing.

Each one now has a test that fails without its fix. The world-reach flood uses
the real jump, and it still finds no leak.

## The kites

Level Two had no adversary. The maintainer asked for monsters that fly and
search fast, "maybe A*". The Wrack Kites are the wreckers' old sounding
kites, still flying and still hunting a light.

A kite plans with A* over x, y, z and w. Godot's `AStar3D` keeps only 3D
points, so the graph keeps each point's w in a table. The cost adds 3 for
each unit of w. The kite then prefers to fly round a problem rather than shift
through it. It shifts at 0.6 w a second; Alis shifts at 4.2.

A kite does not read where Alis is. It keeps a belief, as the Lamplighter
does, and flies to its peak. It sees only in its own band of w, and a roof
hides her. Before it sounds, it warns for one second. The maintainer chose
"mark, then catch": the first hit marks her and calls the watch, and a second
hit takes her. The dodge test models a player: 0.4 s to react, then a real
shift. It fails if the warning is removed.

## Still open

The bot takes 28 s on Level Two, against 56 s on Level One. The kites and the
keeper made it harder, but not longer. That needs a level-design pass, not
padding.
