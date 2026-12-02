# Handoff: verify and tune in the engine

This round of work was written without access to a Godot binary, so everything
below has been **statically checked only** (GDScript lint for syntax, unknown
functions, missing resources) and the art/audio were rendered and measured.
Nothing has been run in-engine. First job for a session that has Godot:

```sh
make test      # smoke tests (updated for every system below)
make godot     # play the prologue and look
```

## What to look at first
1. **Brightness / washout.** Stained glass is now unshaded; `tonemap_white = 5`,
   `glow_hdr_threshold = 1.25`. If glass still blows out or looks too dim, tune
   `albedo_color` in `_add_stained_glass_window` and the light energies in
   `_build_environment`. `[` / `]` adjust exposure live.
2. **Hands.** `_build_first_person_hands` (capsule sleeve/fingers, brass cuffs,
   wrist lens, walk bob in `_animate_view_model`). Check framing at 78 FOV.
3. **Crosshair.** `_build_reticle` / `_update_reticle`: ray vs. ghost block
   AABBs, shows w-band + shift needed. Check readability and that the ray
   picks the intended block.
4. **Moving slices.** `SliceBlock.make_dynamic/step_motion` + `_step_dynamic_blocks`.
   Verify riders are carried correctly and nothing becomes solid inside the
   player (blocked flag). Orrery Wing is `_build_orrery_wing`.
5. **Audio.** `audio_director.gd`. Beds loop, hum pitch tracks `w`, grind fades
   with moving slices. Mix levels are guesses.
6. **Story.** `STORY_LINES` + `_story_tick`. Check timing/readability of subtitles.

## Known risks (unverified)
- Compatibility renderer: glow/tonemap/sky shader need Godot 4.4+.
- Light count limits in `project.godot` (`max_renderable_lights`, `max_lights_per_object`).
- `Sky` shader uses `textureLod`; fog sky blending.
- Rider carry uses `move_and_collide`; may need tuning.
- Tesseract edge rods are re-posed each frame (~32 meshes): fine, but profile.

## Regenerating art/audio
`make art` (python3, numpy, scipy, pillow, playwright+Chromium).

## Ideas not yet done
- Voice acting or stylised mumble for radio lines (currently chirp + text).
- Per-level orrery-style "teaching" moments in Levels 1-3.
- Real controller support; options menu (volume sliders, brightness).
- Proper reflection probes / SSR for the tide (needs Forward+ renderer).
