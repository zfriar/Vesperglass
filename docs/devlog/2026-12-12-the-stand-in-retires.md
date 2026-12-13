---
date: 2026-12-12
categories:
  - Making of
  - Process
---

# The stand-in retires

*2026-12-12. By the maintainer, drafted by Claude.*

Early in the project, the Prologue was one long corridor. When the real Keep
replaced it, the corridor stayed as a test fixture: many checks and most of
the look captures still ran on it. Nine pull requests (#150 to #158) moved
them to the real Keep and then deleted the corridor.

<!-- more -->

## A stand-in can hide bugs

A check that runs on a stand-in tests the stand-in. When the checks moved,
one found a real bug: two candelabra in the vault stood over the Heart's
pit, on a floor that is there in only some slices. In every other slice
they hung on the air. The corridor's check never saw them, because it knew
only the corridor's floors.

The move also found a dark room. The captures had shown the corridor's
Orrery chamber, and the real one was darker. It now has a chandelier, and
its warm light reaches the floor.

## Sort each failure before fixing it

On the real Keep, the main smoke test failed 26 different checks at first.
Each one was sorted into one of three kinds before anything changed:

- **A rule in the real Keep replaced it.** For example, the Keep merges the
  candle lights of a group into one light, so no candelabrum owns a light.
  The new check asks that every candelabrum is in a warm light's reach.
- **It was the corridor's own.** Its bridges and its vault facade do not
  exist in the Keep. Where the Keep has the same idea (a slice block that
  is there in some slices only), the check uses the Keep's version.
- **It could be a real gap.** These were checked one at a time. One was the
  floating candelabra.

## A decision about richness

The corridor had more decoration than the Keep has now: four banners, not
two. The maintainer chose to keep today's Keep as the floor and to print
the richer counts as targets on each run
([ADR 0050](https://zfriar.github.io/Vesperglass/adr/0050-decoration-counts-floor-and-targets/)).
The test fails only if the Keep loses decoration, and the targets stay in
view.

## Lessons about the tools

- A push can fail without an error. The pre-push checks take about six
  minutes, and the network connection can close while they run. A
  keepalive fixes it, and a check of the remote confirms each push.
- A new branch must start from the main branch on the server. Two times, a
  branch started from an old local branch and carried a commit that was
  already merged in another form.
