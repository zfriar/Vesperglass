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

### The first Forward+ frames looked broken
The walls were a washed-out grey and the gallery floor was black. Bisecting by
subtraction found the grey:
- With every light, the ambient light, reflections and fog off, the stone still
  glowed.
- Writing `EMISSION = vec3(0.0)` in `shaders/stone.gdshader` made it dark.

### The cause
`_make_block_material` gave each slice block emission: 0.30 above saturation
0.35 (meant for slice feedback) and 0.08 below it. Slate `PLATFORM_COLOR`
(#344958, s = 0.41) and the other blue-grey stone crossed that line.

### The fix
Textured blocks now glow only above `FEEDBACK_SATURATION` (0.5), which keeps
phase teal (0.62) and vault crimson (0.53). Plain blocks are unchanged.
- The fold bridge's high slice in the corridor fixture (#63b7c8, s = 0.505)
  also keeps its glow.
- Some blocks lose their glow:
  - the specimen shelf and the Farshore plinth (#6a7cbb, s = 0.43), which are
    props, not feedback;
  - the calibration and Index phase partitions (#6a5360, s = 0.22), which
    had only the faint 0.08 lift. Off-slice, their ghost shader still marks
    them.
- Under Compatibility the glow was faint but not zero. Removing it darkens slate
  blocks a little: up to a mean of 3.8 levels of 255 per view, p99 13-23, on
  about 10% of the pixels at most. The vault partition is unchanged (p99 8).
  See `shots/contact_17_compatibility_block_glow.jpg`.
- The black gallery floor also went away with the fix. We did not establish why.

### Frame times
After the fix, both renderers give near-identical frames
(`shots/contact_15_forward_plus_parity.jpg`). Frame times from one run each, p95
in ms:

| View | Compatibility | Forward+ | Forward+ with SSAO, SSIL, volumetric fog |
| --- | --- | --- | --- |
| keep_gallery | 14.0 | 22.8 | 32.6 |
| roof_arrival | 12.4 | 16.9 | 27.4 |
| chart_hall | 12.6 | 23.7 | 33.3 |
| orrery_chamber | 8.2 | 13.2 | 19.9 |

Forward+ costs 1.4-1.9x the Compatibility p95, and 2.2-2.6x with the effects.
The effects add soft contact shadow, but the volumetric fog flattens the night
exterior to blue-grey (`shots/contact_16_forward_plus_effects.jpg`, Compatibility
on the left). None of them closes the board's gap, which is in content: roofs,
relief and key lights.

## Decision
Keep Compatibility, confirming ADR 0002. Stone and textured slice blocks glow
only in the slice-feedback colours (REN-6), so the frame reads the same under
either renderer and a later switch costs only settings. A smoke check guards
the rule.

## Consequences
- On the reference iGPU, Compatibility measured 8-14 ms p95 in this run, while
  Forward+ alone went over the 16.7 ms budget in three of four views. PRO-7
  itself stays partial: hot runs still reach 16-18 ms.
- Option (c) of the spike, SDFGI, is moot here and was not measured. It is
  Forward+-only, and Forward+ alone already misses the budget.
  Baked lightmaps (`LightmapGI`) also work under Compatibility, so they are the
  path to deeper shadows and candle bounce on this hardware.
- Revisit if the minimum spec becomes a discrete GPU: `--rendering-method
  forward_plus` already gives a matching frame to start from.
- Art passes now go to relief and roofs (the next HANDOFF step), judged under
  Compatibility.
