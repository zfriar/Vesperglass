# 003 Look: measurable visual targets

Art direction is fixed (`assets/moodboard.png`, `ART_DIRECTION.md`). These
targets turn "not washed out" into numbers that `tools/shot_stats.py` checks.
Thresholds are for 1280x720 captures at brightness 0.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| LOOK-1 | `make shots` captures: title, gallery_start, hud_busy, crosshair, glass_close, glass_far, candles, vault, bell_throat, orrery_islands, orrery_chamber, saltbreak_causeway, drowned_index (HUD set also at 1920x1080). | `tools/capture.gd` | verified (`make shots`, strict stats) |
| LOOK-2 | No shot is blown out: < 1% of pixels have all channels >= 250. | `shot_stats.py` | verified (`make shots`, strict stats) |
| LOOK-3 | No game shot is crushed: < 20% of pixels have luma < 4. | `shot_stats.py` | verified (`make shots`, strict stats) |
| LOOK-4 | Stained glass shows distinct jewel colors at close range and at distance: inside each window's screen rect, saturated pixels (S > 0.35, V > 0.2) fall into at least 4 of 12 hue bins with >= 5% share each, and < 2% of the rect is clipped. | `shot_stats.py` on glass_close, glass_far | verified (`make shots`, strict stats) |
| LOOK-5 | Candle and lantern light reads as local warm pools with bloom on the flame, not a global yellow wash: the warm pool is brighter than the surrounding floor and the flame core is the brightest feature. | review of `candles`, `orrery_chamber` | verified (review: contact_02, candles, orrery_chamber) |
| LOOK-6 | Every change that alters the look ships a before/after contact sheet in `shots/` (elephant). | `tools/contact_sheet.py` | verified (contact_01..04) |
| LOOK-7 | No stained-glass window stretches its glass: each window uses the generated shape nearest its quad (the full window or one of four lancets), within 10%. | `tests/demo_smoke.gd` (every window in the hub); `tools/gen_glass_banner.py` | verified (2026-12-12): 18 of the hub's 20 windows were squeezed, the worst to 0.31 of the art's width; now all within 3% |
