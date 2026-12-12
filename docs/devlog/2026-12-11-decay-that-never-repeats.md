---
date: 2026-12-11
categories:
  - Making of
  - Art
---

# Decay that never repeats

*2026-12-11. By the maintainer, drafted by Claude.*

The keep must look old: a decaying gothic place, held back. The art work
today was lanterns, a mosaic you can walk on, and the first cobwebs. One
question changed how all decay is made from now on: if the textures tile,
does the wear tile too?

<!-- more -->

## Lanterns and a floor of real stones

The Saltbreak's lanterns were stacked boxes. Now they are turned iron
posts with knops, a brass collar, corner mullions and a domed cap, made
with the same lathe and sweep as the chandeliers.

The feature mosaic read as a fine pixel grid. Now each tessera is a real
stone. A grid of cells, each with one stone whose center moves a little,
gives a hand-laid look. Each stone takes one color from the design at its
center, and each joint has its own width. Bands narrower than a stone
broke up, so the thin lines became brass strips laid over the stones.
The Chart Hall also has a compass rose round its map table, laid once
across 7 m of floor.

## Does the wear tile too?

A first try baked lost stones into the mosaic tile. The maintainer asked
the right question: will they all look worn in the same way? Yes. The tile
repeats every 2.5 m, so the Chart Hall shows about 36 copies of the same
holes, in a grid. Damage in a grid looks false faster than a clean floor.

The walls had already solved this. The stone shader reads an ID map (which
block each pixel is in), and it gives each block in each copy of the tile
its own tone and tilt, from a hash. So the mosaic got an ID map, and the
shader got one more value: `lost`. A second hash per stone, weighted by a
12.5 m map of grime, decides which stones are gone. No two copies of the
tile lose the same stones. ADR 0038 makes it the rule: decay comes from the
shader, never from a tiling texture.

## Cobwebs that touch the stone

The first web texture was a neat spiral, like a Halloween decoration. An
abandoned web is messy: torn gauze, tangled strands, a ragged edge. The
second try looked like that.

Placing the webs taught more than drawing them. The room data says where
walls should be, but a balcony's rectangle has an open side. So each web
probes for its two walls and its ceiling first, and hangs only where all
three are stone. In the doorways, the first webs hid behind the ward gates'
brass frames. An opaque red test material showed that the sheets were in
the right corners, and that the silk was too faint. Now they hang on the
room side, faint on purpose. Your eye decides if they must show more.

## What is next

Webs in the other chapters, and wear set per place: footpaths through the
doorways, damp by the sea. The guide
[Wear a place](https://zfriar.github.io/Vesperglass/guides/wear-a-place/)
gives the steps.
