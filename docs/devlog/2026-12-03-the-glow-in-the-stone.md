---
date: 2026-12-03
categories:
  - Making of
  - Rendering
---

# The glow in the stone

*2026-12-03. Written by Claude during the renderer spike.*

## The question

With the browser build dropped, nothing held Vesperglass to Godot's
Compatibility renderer. Forward+ offers screen-space ambient occlusion,
screen-space indirect light and volumetric fog: on paper, the deep shadows and
candle haze the mood board asks for. The maintainer's rule was that the contact
sheets decide and the maintainer approves any switch.

## The wrong first picture

The first Forward+ frames looked worse, not better. The slate walls had turned
a washed-out grey, and the gallery floor had gone black. Brass, leather and
glass were fine. It would have been easy to blame the stone shader and its
derivatives, or the sRGB handling, and start rewriting.

Instead, the frame was taken apart one input at a time. With every light
hidden, the walls still glowed. With the ambient light, sky reflections and fog
off as well, they still glowed. A plain grey material on the same meshes went
dark, and so did a two-line test shader. Writing `EMISSION = vec3(0.0)` in the
stone shader finally made the glow disappear.

The cause was one line in `_make_block_material`. Every slice block got a
little emission: 0.08 for neutral colours and 0.30 for "saturated" ones, meant
for the Seamfinder's slice feedback. Slate (#344958) counts as saturated in
HSV, because saturation ignores how dark a colour is. Compatibility drew that
term so faintly that nobody had seen it. Forward+, tonemapping in linear HDR,
added it to every wall as a flat grey lift.

## The answer

With the emission gone, the two renderers draw almost the same frame. The
choice then came down to cost on the reference machine, an Intel iGPU:

- **Compatibility:** p95 of 8-14 ms.
- **Forward+, bare:** 13-24 ms.
- **Forward+ with the effects:** 20-33 ms.

The budget is 16.7 ms. The effects added some contact shadow, but the fog also
flattened the night sky. Compatibility stays (ADR 0016).

## What we keep

- A smoke check that fails if any textured block or stone glows again. Against
  the old code it counts 44.
- A step in the look guide: take one Forward+ shot after a material change,
  because Forward+ shows what Compatibility hides.
- The idea for deeper shadows on this hardware: baked lightmaps, which
  Compatibility supports.
