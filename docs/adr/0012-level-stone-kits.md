# ADR 0012: One stone family, a different look per level

- **Status:** accepted
- **Date:** 2026-12-03
- **Specs:** ATM-11 (specs/011-atmosphere.md)

## Context
After ADR 0011, every level was built from the same saltstone walls on the
same mosaic floor. The Keep, the Unwritten Ward, the Saltbreak Causeway and the
Drowned Index read as one place, and the fine mosaic read as a screen-door
grid, not stone. The mood board's first material swatch is dark, worn
flagstone; its quatrefoil inlay is an accent. The maintainer asked for levels
that feel distinct and unified at once, by varying which elements each level
uses rather than using all of them everywhere.

## Decision
- **Floors are flagstone; the mosaic is a feature floor.** The stone generator
  takes a "cut" (`tools/gen_textures.py`: `SALTSTONE`, `FLAGSTONE`). Flagstone
  is 4 courses of 0.45-0.8 m slabs, flatter than the wall blocks, with broken
  edges, mortar lost in places, and centers worn hollow and polished by feet.
  It bakes its own ID map, so the stone shader varies every slab. The mosaic
  stays only where the story asks for it: the Chart Hall (the Keep's map
  table), the treasury vault, and the Ward's archive.
- **Each level has a look:** shader uniforms over the shared stone
  (`StoneMaterial.LOOKS`, chosen by `main.stone_look()`):
  - **The Keep:** cold slate, soot and damp streaks, salt in the low joints.
  - **The Ward:** warmer and drier, dusty with its archive.
  - **The Saltbreak:** bleached and salt-bloomed, its low decks spray-wet.
  - **The Drowned Index:** sea-green, wet to a ragged tide line, algae under it
    and in the wet joints.
- **The look pass runs once per pixel,** after the triplanar blend. Each layer
  is skipped when its uniform is off, so the defaults leave the stone as
  ADR 0011 left it.

## Consequences
- The Ward, the Saltbreak and the Drowned Index now differ clearly by place
  and still read as one Keep: the same bond, the same per-block variation, the
  same macro grime. The Keep's own look (faint streaks, salt low in the joints)
  is subtle on purpose: it stays the board's base slate. Its gritty soot
  belongs under specific fittings, which come with ATM-10.
- **Limits:**
  - Bloom rises from one height per level (`bloom_base`). Rooms far above it
    keep only a trace of salt in their joints, and rooms below it get none.
  - Joint-masked effects (algae, salt) fade to the kit's measured joint
    share (`StoneMaterial.KITS`: 0.158 walls, 0.031 floors, pinned by a test)
    where the unfiltered ID map would alias, past about two ID texels per pixel.
  - On 45° walls the streaks are thresholded per projection, then blended, so
    they keep their contrast.
  - Flags get under a third of the walls' block tilt (`block_tilt` 0.06, walls 0.20). Tilted
    wet flags each caught the moon like a lit panel.
- `StoneMaterial.upgrade` takes a list of stone albedos (each finds its
  `_ids.png` beside it) and a look name.
- Wet stone uses roughness 0.34, not a mirror: at 0.18 tilted slabs mirrored
  the moon and read as ice (0.75% of the Saltbreak view clipped; 0.06% at
  0.34, and 0.00% once flags were laid level).
- The hall's feature mosaic still reads as a fine grid up close. Larger
  tesserae are a separate pass.
- **Evidence:** `shots/contact_11_level_kits.jpg`; flagstone generator tests
  in `tools/tests/test_atmosphere.py`; kit and look checks in
  `tests/unit_test.gd`. All are mutation-checked.
