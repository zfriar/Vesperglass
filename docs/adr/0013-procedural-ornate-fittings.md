# ADR 0013: Ornate fittings from two procedural tools, lathe and sweep

- **Status:** accepted
- **Date:** 2026-12-03
- **Specs:** ATM-10, ATM-6 (specs/011-atmosphere.md)

## Context
The maintainer found the chandeliers and candelabra "not at all as ornate as
the mood board". Each fitting was a pile of primitives: a torus ring, box
crossbars, cylinder candles and sphere flames. The board shows tiered
wrought-iron chandeliers with scrolled arms on a chain, and turned-brass
candelabra with drip pans. The brief is gritty fantasy meets steampunk.

The project has no artist and no modelling pipeline. Art comes from generators
in code, so a new fitting had to be code too.

## Decision
`levels/fittings.gd` builds the fittings from two tools:

- **lathe:** a profile turned about the y axis. It makes the turned-brass
  balusters with their knops, the domed foot, the drip pans and cups, the
  melted wax candles and the teardrop flames.
- **sweep:** a tube along a path, with parallel-transported frames so it does
  not twist. It makes the S-scroll arms, the C-curls, the oval chain links and
  the wax drips.

A cog (an extruded toothed ring) on the column is the steampunk note.

- **The chandelier:** a 2 m iron hoop of 12 scrolled arms round a turned
  column with a cog at its crown, a 6-arm upper tier and a finial drop. After
  the level is built, `Fittings.ceiling_above` casts a ray straight up against
  the meshes above each chandelier (native `TriangleMesh.intersect_ray`), and
  its chain is built to that exact length. That reaches the roof beam in every
  level today (1.28 m in the Keep, 1.37 m in the Drowned Index). It skips
  slice blocks (their ghosts show while a level is built, and some move) and
  glass. Under an open sky it falls back to 1.8 m, with no ceiling rose.
- **The candelabrum:** a scrolled tripod, a domed foot, a baluster stem with a
  cog knop, 4 arms and a taller central candle.
- **Each one varies:** candle heights and drips come from a seed taken from the
  fitting's position.

Each fitting is one indexed mesh with one surface per material (iron, brass,
wax, flame), so an ornate fitting draws no more often than the primitives did.
The node names, groups, lights and flicker are unchanged, so the light
clusters and tests still find them.

## Consequences
- **Sound geometry, tested:** `tests/unit_test.gd` checks that no triangle is
  wound against its normals, and that the lathe, sweep and cog face outward
  (a part flipped whole would keep its winding consistent). It also checks
  unit normals, candle counts, one surface per material, shared vertices, a
  triangle budget, and the chain's reach and fallback.
  - Winding and normal mutations fail.
  - The lathe smooths its normals across turns gentler than 40° and keeps
    creases at rims, so balusters shade without bands.
  - The test also caught two real bugs: a cog rim that was culled, and a
    closed ring that repeated its seam point.
- **Cost:** about 15.6k triangles per chandelier and 5.5k per candelabrum.
  - A paired A/B of all 21 fittings' meshes (`profile.gd --ab=fittings`, an
    upper bound) gives +0.0 to +0.4 ms in most views and +0.7 ms in the
    gallery, which has two chandeliers close by. Every view keeps p95 under
    16.7 ms.
  - Indexing the mesh was the big saving: Compatibility shades each vertex
    once per light pass.
  - The fittings' shadows were not the cost.
- **Colour:** the fittings use aged brass (`#a68a5c`) as a metal (metallic
  0.85, roughness 0.38), with the old wax colour.
  - As a dielectric the brass washed out to ivory beside its own candles. As a
    metal it shows gold highlights and a dark body that reflects the night.
  - The vault's mid-tone saturation is now 0.55+ (prints as 0.55 or 0.56 by
    run), just over ATM-1's band (`main`: just under). The stouter candelabra show more lit brass. It is
    accepted as a marginal miss.
  - `candles` ATM-4 fell from about 1% to 0.6-0.8%. The flames are 11 cm, about
    four times life as the board paints them, but smaller than the old 5 cm
    spheres. Key lights are the fix, not larger flames.
- **Next:** sconces and lanterns can use the same tools.
