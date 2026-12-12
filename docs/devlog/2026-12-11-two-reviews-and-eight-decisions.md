---
date: 2026-12-11
categories:
  - Making of
  - Process
---

# Two reviews and eight decisions

*2026-12-11. By the maintainer, drafted by Claude.*

Tonight the game had its first outside eyes, but they were not players.
Two review agents looked at it: one as a first-time player and art
critic, one as an architect. Each found things that the test suite cannot
see, and each ended with questions that only the maintainer can answer.
The answers are now eight ADRs, and four of them are already built.

<!-- more -->

## How a review agent works here

A review agent is a second Claude session with a written brief. It works
in its own copy of the repository (a git worktree at `main`), never in
the checkout where the main work goes on. It writes only to a scratch
folder. Every Godot run points `XDG_DATA_HOME` at a sandbox, so the
player's save, settings and keys cannot change, and the agent proves it
with before and after `stat` lines. It cannot hold a gamepad or watch a
live window, so it plays by captures, by the traversal bots' routes and
by reading what the game tells the player. Its report says so.

## What the player review found

The worst finding was in Level Three. The West Index Warden stood 1 m in
front of the spawn, in Alis's slice. One step, and he caught her in 3.7
seconds, and the whole chapter restarted. ADR 0034 held him only until
her first move. Now his post is 4 m away, he starts with his back to her,
and his band begins just above her starting slice: she meets him first
as a ghost. A sighting returns her to her last checkpoint with what she
carries, and the tools refill, because without the refill two wasted
Lures could leave the Lure bay with no way through
([ADR 0039](https://zfriar.github.io/Vesperglass/adr/0039-an-index-sighting-returns-to-a-latch/)).

The second finding was color. A ghost took its block's own color, so a
wooden ghost was amber, the Echo Spool's color. Now every ghost is tidal
glass, with a small hint of its material
([ADR 0040](https://zfriar.github.io/Vesperglass/adr/0040-ghosts-are-one-teal-family/)).

The third was stone. White lines flickered in the joints of the
Saltbreak's dark arches. An experiment found the cause: the normal map's
bevels turned toward the moon on faces that turn away from it, and caught
its light. The shader now knows where the moon is. The roof stone also
read as pale limestone. Less moonlight did not help (the tone mapper
compresses bright values), so the stone itself now weathers dark where
the keep meets the sky.

Two more decisions wait to be built: the Chart Hall floor drops to third
in what the eye finds
([ADR 0041](https://zfriar.github.io/Vesperglass/adr/0041-the-floor-is-third/)),
and clues in the world become engraved diagrams, with exact numbers in
the field log
([ADR 0042](https://zfriar.github.io/Vesperglass/adr/0042-clues-are-diagrams/)).

## The enemies

A third agent dressed every adversary for its job. The Index wardens'
purple robes became oxblood, and their gold bells became patinated helms.
The Saltbreak watch stopped being a copy of the Ward's and got a tarred
oilskin and a sou'wester. The kites became battened, finned kites, whose
ghosts no longer look like coil springs. The wear is baked into vertex
colors: no texture and no light. The Lamplighter did not change, because
it already reads well.

## What the architect found

The keep has no rock. Its foundations stop 4.5 m above the sea. The Ward
and the causeway stand in the Prologue's own ring of islands, and the
far Keep on their skyline is about five times the real one. The walls
are 0.4 to 0.6 m thick, so doors look like holes cut in paper. The
maintainer chose one real site plan with the Keep on a rock
([ADR 0043](https://zfriar.github.io/Vesperglass/adr/0043-one-site-plan/)),
sea-fortress walls as a visual skin with no change to collision
([ADR 0044](https://zfriar.github.io/Vesperglass/adr/0044-sea-fortress-walls/)),
supports for slice platforms with a few floating on purpose
([ADR 0045](https://zfriar.github.io/Vesperglass/adr/0045-slice-platforms-show-supports/)),
and the Drowned Index as a crypt under the rock, reached from the sea
([ADR 0046](https://zfriar.github.io/Vesperglass/adr/0046-the-index-is-a-crypt-under-the-rock/)).

## What to learn from it

- **A probe beats an opinion.** The Index finding had a probe behind it
  (caught at 3.65 to 3.68 s), and the architect had a support probe. Both
  were easy to check and hard to argue with.
- **Change one fail state, check every dead end.** Keeping progress on a
  sighting looked strictly kinder. It was not, until the tools refilled.
- **A test that crashes is not a test that fails.** The first version of
  the moon check crashed on an unset uniform; the fixed version fails on
  its own message (283 of 283 stones without the moon).
