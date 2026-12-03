# ADR 0010: One key light per cluster of candles

- **Status:** accepted
- **Date:** 2026-12-02
- **Specs:** PRO-7, REN-2

## Context
The hub missed 60 fps on the reference iGPU (PRO-7). Paired A/B runs showed it
is bound by per-pixel lighting and the moon's shadow pass, not by triangles or
draw calls: all omni lights off saved 3.6-4.6 ms; cutting triangles 7x saved
nothing; splitting meshes into light cells made it slower. The Compatibility
renderer gives each mesh every light whose range touches its bounds and loops
over that list for each of its pixels, so big merged meshes paid for every
candle near them. The hub had 54 omni lights, 33 of them one per candle
fixture. HANDOFF Decision 5 offered: (A) one key light per cluster, (B) bake
the static rooms with LightmapGI, (C) accept 55-60 fps.

## Decision
Option A. After the hub is built, its candle-fixture lights are grouped by
**leader clustering** (`levels/light_clusters.gd`): the first unused light in a
fixed order seeds a group of every unused light on its floor (within 1.5 m of
height) within 9 m horizontally. Each group becomes one light at the
energy-weighted centre, `brightest x sqrt(n)` bright, reaching as far as every
member did, with the members' mean colour and flicker. The flames, wax and
brass stay; only the lights merge.

Leader clustering, not single linkage: chaining nearest neighbours turned a
hall's row of sconces into one light; a seed radius caps every group.

Baking (B) was rejected for now: the Keep's 4D geometry moves through the
slices and cannot be baked, so baked static rooms would light differently from
everything that shifts, and lightmaps add build time and large binaries to git.

## Consequences
- 54 -> 40 lights (33 candle lights -> 19). Paired A/B: -1.3 ms gallery,
  -0.5 ms Chart Hall, -0.6 ms roof. The look is near-identical
  (`shots/contact_08_candle_clusters.jpg`).
- It does not by itself hold 60 fps every frame when the laptop is hot; the
  remaining levers are the renderer itself (the engine/renderer spike, which
  may supersede ADR 0002) and the moon's shadow pass.
- A new candle fixture must use one of the groups `level_candelabrum`,
  `level_chandelier` or `level_candle_sconce`, or its light is not clustered.
  The smoke test fails if any fixture keeps its own light or stands outside a
  warm pool.
- Only the hub clusters (`cluster_candlelight`); the older chapters keep one
  light per fixture until they are rebuilt.
