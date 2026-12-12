# ADR 0038: Decay comes from the shader, not from the tile

- **Status:** accepted (2026-12-11; the maintainer can change it)
- **Date:** 2026-12-11
- **Specs:** 011 (ATM-9, ATM-11, ATM-11c); HANDOFF item 8b

## Context
The maintainer asked for a decaying gothic keep, held back: cobwebs, lost
and broken pieces, wear that is not the same everywhere. The textures are
tiles. The mosaic repeats every 2.5 m, so the Chart Hall (15 m by 16 m)
shows about 36 copies of it. A first try baked lost tesserae into the
tile. Every copy then had the same holes in the same places: a grid of
damage, which reads as false faster than a clean floor. The maintainer
asked if the wear would look the same everywhere. It would.

## Options considered
1. **Bake the decay into the tile.** Simple, and free at run time. The
   decay repeats with the tile.
2. **More tile variants**, each with its own decay, chosen per surface or
   per room. The repeat is longer, but it is still in each room, and each
   variant adds files to make, import and test.
3. **Decay in the shader.** The tile holds only the structure (where each
   stone is: an ID map). The shader decides each stone's history per copy
   of the tile, from a hash of the stone and the copy and from a
   world-space map, and per place, from uniforms. `shaders/stone.gdshader`
   already does this for tone, tilt and dressed faces (ATM-9), and for the
   levels' looks (ATM-11).

## Decision
Option 3.
- **No decay is baked into a tiling texture.** A texture that is laid
  once (the Chart Hall's compass rose) can keep its own decay, because
  it has no copies.
- Decay is a uniform of the shared shader, set per kit (`StoneMaterial.KITS`)
  or per place (`StoneMaterial.LOOKS`). The first is `lost`: the share of
  stones gone where the world-space grime map says the floor is most worn.
- A new tiled surface that needs decay gets an ID map
  (`*_ids.png`) and joins `StoneMaterial.upgrade`.

## Consequences
- The decay does not repeat, and each place can wear in its own way
  (damp by the sea, soot by the lamps) with no new textures.
- A per-pixel cost on the upgraded floors: one more hash, and only where
  `lost` is above 0. The maintainer's direction is feel first, and speed
  work comes with the packaging at the end. HANDOFF records the cost.
- On low quality, the stone shader is off, so these surfaces show no decay.
- Each ID map has a test that it is current (`tools/tests/test_atmosphere.py`).
