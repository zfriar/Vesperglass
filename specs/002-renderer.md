# 002 Renderer: Compatibility contract

The game targets `gl_compatibility` so it runs on integrated GPUs (reference
machine: Intel Raptor Lake iGPU, Mesa 23.2, OpenGL 4.6).

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| REN-1 | Every environment feature used (filmic tonemap + white, glow, adjustments, depth fog with `fog_sky_affect`, sky shader, MSAA 2x, directional shadow) visibly takes effect under Compatibility. | `tools/renderer_check.gd`: toggling each feature changes the frame | verified (`make renderer-check`: all 8 features exceed 3x frame noise) |
| REN-2 | No visible mesh that matters for lighting (floors, walls, vault, chamber) is reached by more omni lights than `max_lights_per_object` (12); lights past the cap are dropped silently by Compatibility. | `tools/light_audit.gd` | verified (cap raised 12 -> 16 in project.godot: 0 surfaces over cap in all four scenes; only thin trims lose a glint; cost within noise; contact_04) |
| REN-3 | Total visible omni/spot lights per scene stay under `max_renderable_lights` (64). | `tools/light_audit.gd` | verified (max 28) |
| REN-4 | Only the moon casts shadows; omni lights do not (each shadowed omni costs extra passes in Compatibility). | `tools/light_audit.gd` | verified |
| REN-5 | Any feature unsupported by Compatibility is replaced or the renderer is switched deliberately, and recorded in `HANDOFF.md`. | review | verified (nothing needed replacing; Compatibility kept, see HANDOFF) |
| REN-6 | Stone and textured slice blocks are lit by the world only, except the slice-feedback colours (saturation above `FEEDBACK_SATURATION`, 0.5: phase teal, vault crimson, fold-bridge cyan), so the frame reads the same under Compatibility and Forward+. | `tests/demo_smoke.gd`: fails with 36 stone and 2 other blocks when the rule is switched off, if feedback blocks stop glowing, or if the threshold leaves the slate-to-vault gap; `shots/contact_15_forward_plus_parity.jpg`, `shots/contact_17_compatibility_block_glow.jpg` | verified (Compatibility: slate blocks darken slightly, mean up to 3.8 levels of 255, p99 13-23; vault unchanged. Forward+ loses its flat grey walls) |
| REN-7 | The renderer is chosen by a measured spike on the reference iGPU: contact sheets against the board and `tools/profile.gd` frame times, recorded in an ADR. | `make profile` on both renderers; `shots/contact_16_forward_plus_effects.jpg`; ADR 0016 | verified (Compatibility kept: Forward+ p95 13-24 ms bare and 20-33 ms with SSAO, SSIL and volumetric fog, against 8-14 ms and the 16.7 ms budget) |
