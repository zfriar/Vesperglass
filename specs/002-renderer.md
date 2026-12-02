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