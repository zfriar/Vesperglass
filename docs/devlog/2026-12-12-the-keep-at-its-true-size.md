---
date: 2026-12-12
categories:
  - Making of
  - Process
---

# The Keep at its true size

*2026-12-12. By the maintainer, drafted by Claude.*

Four more pull requests today continued two decisions: one real site plan
([ADR 0043](https://zfriar.github.io/Vesperglass/adr/0043-one-site-plan/))
and walls that look like a sea fortress
([ADR 0044](https://zfriar.github.io/Vesperglass/adr/0044-sea-fortress-walls/)).
Each one has a test that fails when the change is taken out.

<!-- more -->

## The Keep on the skyline was five times too big

From the Unwritten Ward and from the causeway, the player sees the Keep
across the water. That Keep was built by hand, and it was about five
times the size of the real one. It also did not change when the real
Keep changed.

Now a small builder, `KeepModel`, reads the Prologue's rooms, the Bell
Tower, the annex and the Orrery chamber, and builds the far Keep from
their numbers. The test measures the built model: its spans must be
within 10% of the real footprint (40 m by 103 m). At five times the
scale, the test fails.

The distance came from two limits that we measured. At 70 m, the Keep
filled the view from the Ward's water stair. At 110 m, the spire was 26
degrees over the square, and the square's south wall hides anything
under 29 degrees. A traversal test (L1-7) checks that sightline. At 88 m
both views are clear.

## A copy under the floor

The Prologue builds an arcade of pointed arches under the Keep. The
other chapters copied the whole exterior, so they also built that
arcade, under their own floors, where nobody saw it. Now only the
Prologue builds it.

One test counted arch stones in Saltbreak and wanted at least 250. That
number included the copied arcade. Saltbreak's own arches have 196. We
changed the test to 190 and wrote the reason in the test and in the pull
request. A test that is wrong is changed with its reason; it is not
quietly made weaker.

## Ribs that land

In the Drowned Index, each vault rib ended at a corbel halfway up the
wall. Now a pilaster carries it down to a plinth on the floor, on both
walls: 74 pilasters in the Index's halls.

The pilasters found a problem in another system. The cobweb placer looks
for corners and ledges, and the top of a pilaster is a ledge. Its webs
hung from the ledge's edge and looked as if they floated, and the cobweb
test failed. Each pilaster now carries a flag, `Fittings.NOT_A_SURFACE`,
and the probes do not count it as a surface.

## Walls with depth

The Prologue's collision walls are 0.6 m thick. A sea fortress has walls
of 1.5 to 2 m. We did not change the collision walls, because the routes
and the traversal bots use them. A visual skin of 1.0 m now stands
outside each outer wall, from the sea up to the wall top. It stops at
each doorway, so each outer door has a deep reveal and a lintel. The
buttresses and the lancets moved out onto the skin's face.

The test checks that each part of the skin reaches the sea, and that no
collision is inside it. That second check found a real fault in the
first version. The annex's roof hangs out past its walls, and the
gallery's skin went up through it. The skin now keeps 0.6 m clear of
every other room.

One more lesson: in a headless test run, Godot keeps no positions for
the copies in a MultiMesh. All the transforms read back as zero. The
builder now keeps its own list of transforms on the node, and the test
reads that list.

## Open questions

- From far away, the extra depth of the walls is hard to see. Does the
  skin need a plinth course or a string course?
- The far Keep's rock is a plain block, and the rose window is hidden
  from the Ward's water stair.
- The skin is in the Prologue only. The Ward, Saltbreak and the Index
  exterior come next.

The steps are in the guide
[Stand it on the sea](https://zfriar.github.io/Vesperglass/guides/stand-it-on-the-sea/).
