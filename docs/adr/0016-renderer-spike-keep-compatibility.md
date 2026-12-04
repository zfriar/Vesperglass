# ADR 0016: Renderer spike: keep Compatibility on the reference iGPU

- **Status:** accepted
- **Date:** 2026-12-03
- **Specs:** REN-6, REN-7, PRO-7, PERF-1..2, ATM-1, ATM-3, ATM-4

## Context
With the browser build gone (ADR 0015), nothing held the game to
`gl_compatibility`, so ADR 0002 was open again. The spike rendered the same five
views (hub hall, candles, gallery start, vault, Orrery chamber) under
Compatibility and under Forward+ (Vulkan 1.3 on the same Intel RPL-U iGPU), then
measured frame times with `tools/profile.gd`.

The first Forward+ captures looked broken: the walls were a washed-out grey and
the gallery floor was black. Bisecting by subtraction found the cause. With every
light, the ambient light, reflections and fog off, the stone still glowed, and
writing `EMISSION = vec3(0.0)` in `shaders/stone.gdshader` made it dark.
`_make_block_material` gave every slice block emission: energy 0.08 for neutral
colours and 0.30 above saturation 0.35, a threshold that slate `PLATFORM_COLOR`
(#344958, s = 0.41) crosses. Compatibility drew that term so faintly that
removing it moves its frames by only 1.4-4 levels of 255, so the approved look
never had it.

After the fix, both renderers give near-identical frames
(`shots/contact_15_forward_plus_parity.jpg`). Frame times, p95 in ms:

| View | Compatibility | Forward+ | Forward+ with SSAO, SSIL, volumetric fog |
| --- | --- | --- | --- |
| keep_gallery | 14.0 | 22.8 | 32.6 |
| roof_arrival | 12.4 | 16.9 | 27.4 |
| chart_hall | 12.6 | 23.7 | 33.3 |
| orrery_chamber | 8.2 | 13.2 | 19.9 |

The effects add soft contact shadow, but the volumetric fog flattens the night
exterior to blue-grey (`shots/contact_16_forward_plus_effects.jpg`). Nothing in
them closes the board's gap, which is in content: roofs, relief, key lights.

## Decision
Keep Compatibility, confirming ADR 0002. Textured slice blocks and all stone get
no emission (REN-6), so the look is the same under either renderer and a later
switch costs only settings. A smoke check guards it.

## Consequences
- The 16.7 ms budget (PRO-7) holds on the reference iGPU; on that machine,
  Forward+ alone misses it in three of four views.
- Option (c) of the spike, SDFGI, is moot here: it costs more than SSIL.
  Baked lightmaps (`LightmapGI`) also work under Compatibility, so they are the
  path to deeper shadows and candle bounce on this hardware.
- Revisit if the minimum spec becomes a discrete GPU: `--rendering-method
  forward_plus` already gives a matching frame to start from.
- Art passes now go to relief and roofs (the next HANDOFF step), judged under
  Compatibility.
