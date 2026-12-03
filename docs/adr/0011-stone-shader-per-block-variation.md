# ADR 0011: A stone shader that varies every block, not every tile

- **Status:** accepted
- **Date:** 2026-12-02
- **Specs:** ATM-5, ATM-6, ATM-9 (specs/011-atmosphere.md)

## Context
The Keep is built from one 2.5 m saltstone tile, and the eye finds its repeat at
once. This was the biggest single source of the "same tile everywhere" read.
A 12.5 m grime and salt layer (StandardMaterial3D's detail layer) helped across a
wall, but not down it. On a lit 25 m probe (`tests/fixtures/material_probe.gd`),
the block surfaces of neighbouring tiles matched pixel for pixel: their
high-passed correlation is 0.99 to 1.00.

The usual fixes rotate, flip or swap whole tiles (stochastic or hex tiling).
They suit organic surfaces. On masonry they break the bond: a joint would stop
at a tile border, or a block would change halfway across.

## Decision
Keep the tile's bond, and vary each block in every copy of the tile.

- **The tile bakes the bond, not the surface.** It keeps the joints, the
  proud blocks with their arrises, and a faint foot crust. Grain, speckle,
  pits and cracks were moved to `saltstone_face.png` (0.8 m), because anything
  baked into the tile repeats every 2.5 m pixel for pixel. The generator also
  bakes `saltstone_ids.png`: each pixel's block centre and face mask, lossless
  and without mipmaps.
- **The shader** (`shaders/stone.gdshader`, Compatibility-safe, triplanar)
  rebuilds each block's centre in world tile units, resolving blocks that wrap
  a tile border, and hashes it with PCG2D. The hash is integer, so it is exact
  on WebGL2, where `fract(sin())` bands. Each block gets:
  - a low-key tone and a slight warm or cool shift, on a cool bias, so the
    slate stays cold against warm brass and lamps;
  - a tilt of its plane, and its own strength of the baked relief (arrises and the face's broad undulation);
  - a dressed face sampled at a random offset and quarter turn. Its normal is
    turned by the same quarter: the map's OpenGL frame is mirrored, so it is not
    the inverse. A Hypothesis test pins this identity.
- **Normals:** the per-plane perturbation is added to the true geometric
  normal (UDN), and that normal comes from `MODEL_NORMAL_MATRIX`. Turned or
  tilted pieces (arches, ramps) and non-uniformly scaled boxes keep their real
  orientation.
- **Derivatives:** every gradient is taken outside the branches and passed to
  `textureGrad`, and the ID map is read with `textureLod(.., 0)`, since
  derivatives are undefined in non-uniform control flow. On axis-aligned walls,
  only one of the three projections is sampled.
- **How it is applied:** `StoneMaterial.upgrade` runs once after a level is
  built. It swaps every opaque, lit saltstone StandardMaterial3D for a shared
  shader material with the same tint, emission, metallic, tile scale and macro
  choice, so the 155 builders that call `_make_material` stay unchanged. The
  merged dressing keeps one draw per material. `stone_shader = false` turns it
  off, for A/B runs.

## Consequences
- **What the probe measures** (`shot_stats` ATM-9, gated under `--strict`): the
  correlation of neighbouring tiles' block surfaces, after a high-pass, so a
  per-block tone offset cannot hide repeating detail. There are three probes,
  one per projection (x, y, z). With the shader off: mean 0.98, max 1.00. With
  it on: mean 0.59, p90 0.67, max 0.74.
  - **Mutation-checked:** no per-block variation fails (1.00), and so does a
    hash that ignores the tile cell (0.94).
  - **An earlier version of this metric was too weak.** It used no high-pass
    and a percentile mask, and gave 0.50 while the baked cracks still repeated.
    The PR review caught it.
- **What still repeats, by design:** the bond itself (joints, course heights,
  arris positions) and the foot crust, every 2.5 m. The stone no longer repeats
  as a whole tile; it is not unrepeating.
- **Cost:** paired ABBA A/B (`tools/profile.gd --ab=stone_shader`) gives
  +0.33 ms gallery, +0.41 ms roof, +0.46 ms Chart Hall and +0.06 ms Orrery,
  inside ATM-6's +0.5 ms. To get there: one PCG call per block (eight 8-bit
  values), projections under 3% weight skipped, anisotropic filtering only on
  albedo and normal, and the face detail faded out by texel footprint (an LOD past about 20 m,
  where its grain is sub-pixel; `face_fade_*` can be lowered by a web tier). A first
  A-then-B measure under-read the cost; ABBA order fixed that.
- **The macro layer moved into world space, as intended.** StandardMaterial3D
  had been projecting it in each block's local coordinates. Its near-black
  grime then landed wherever the world put it, and crushed whole moonlit walls
  (LOOK-3: 26% at hub_roof_east). The grime is lighter now (albedo 0.15, at
  most 0.50 cover). It is mixed before the tint, so it takes the surface's hue.
- **Exceptions:** glass and other transparent or unshaded saltstone keep their
  StandardMaterial3D. Slice-block ghosts were already their own ShaderMaterial
  and are untouched.
- **Other kits:** the same treatment can extend to the mosaic and to per-level
  stone (ATM-11). A level picks its own uniforms and textures, which is how the
  levels can differ while still reading as one Keep.
- This is a material shader, not the renderer. The renderer decision belongs
  to the renderer spike (HANDOFF). That spike picks the best open-source option
  for the game, and the C++ learning goes around it.
