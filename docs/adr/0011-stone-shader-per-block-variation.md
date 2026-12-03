# ADR 0011: A stone shader that varies every block, not every tile

- **Status:** accepted
- **Date:** 2026-12-02
- **Specs:** ATM-5, ATM-6, ATM-9 (specs/011-atmosphere.md)

## Context
The Keep is built from one 2.5 m saltstone tile, and the eye finds its repeat at
once. This was the biggest single source of the "same tile everywhere" read.
A 12.5 m grime and salt layer (StandardMaterial3D's detail layer) helped across a
wall, but not down it. Measured on a lit 25 m probe wall
(`tests/fixtures/material_probe.gd`), some neighbouring tiles still matched
exactly: the worst pair's block faces correlated at 1.00.

The usual fixes rotate, flip or swap whole tiles (stochastic or hex tiling).
They suit organic surfaces. On masonry they break the bond: a joint would stop
at a tile border, or a block would change halfway across.

## Decision
Keep the tile's bond, and vary each block in every copy of the tile.

- **Bake:** the generator also bakes `saltstone_ids.png`. Each pixel holds its
  block's centre (0..1 of the tile) and a face mask, has no mipmaps, and is
  stored losslessly.
- **Shader:** `shaders/stone.gdshader` (Compatibility-safe, triplanar)
  rebuilds each block's centre in world tile units, and resolves blocks that
  wrap across a tile border. It then seeds `hash(centre)` per block for:
  - a tone and a warm or cool shift;
  - a tilt of the block's plane;
  - a dressed face from `saltstone_face.png`, at a random offset and quarter
    turn, with its normal turned back to match.
- **What stays baked:** the tile keeps only the structure (joints, arrises,
  crust at the foot of each course, cracks). Everything baked repeats every
  2.5 m, so the baked per-block tone and mottle were cut back.
- **How it is applied:** `StoneMaterial.upgrade` runs once after a level is
  built. It swaps every opaque saltstone StandardMaterial3D for a shared shader
  material with the same tint, emission, tile scale and macro choice, so the
  155 builders that call `_make_material` stay unchanged. The merged dressing
  keeps one draw per material. `stone_shader = false` turns it off, for A/B
  runs.

All derivatives are taken before any branch and sampled with `textureGrad`,
because derivatives are undefined in non-uniform control flow. On axis-aligned
walls, only one of the three projections is sampled.

## Consequences
- **Probe wall** (`shot_stats` ATM-9, gated under `--strict`): the worst pair of
  neighbouring tiles falls from 1.00 to 0.50, and the p90 from 0.85 to 0.35.
  Mutation-checked: no per-block variation fails, and neither does a hash that
  ignores the tile cell.
- **Cost:** paired A/B (`tools/profile.gd --ab=stone_shader`) gives +0.07 ms
  gallery, +0.24 ms roof, -0.06 ms Chart Hall and +0.08 ms Orrery.
- **The macro layer moved into world space, as intended.** Godot's
  StandardMaterial3D had been projecting it in each block's local
  coordinates. Its near-black grime then landed wherever the world put it,
  and crushed whole moonlit walls (LOOK-3: 26% at hub_roof_east). The grime
  is lighter now (albedo 0.15, at most 0.50 cover). It reads as weathering;
  the shader does the repeat-breaking.
- **Exceptions:** slice-block ghosts, glass and unshaded stone keep their
  StandardMaterial3D. The shader handles only opaque, lit stone.
- **Other kits:** the same treatment can extend to the mosaic and to per-level
  stone. A level picks its own uniforms (tone, warmth, tilt, face strength) and
  textures, which is how the levels can differ while still reading as one Keep.
- This is a material shader, not the renderer. Whether the renderer moves to
  C++ belongs to the renderer spike (ADR 0012).
