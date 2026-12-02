# Handoff

Status on 2026-12-01: **M1 (verified slice) is done**, apart from one human
listening pass. The Prologue and the optional Orrery Wing run, look right by
measurement, and are proven completable by input-driven bots. The next
milestone is the level design itself ([specs/009](specs/009-level-design.md)):
the slice works but its architecture is a straight line and does not yet feel
like Vesperglass Keep.

Everything is tracked as requirements with evidence in [specs/](specs/README.md).

## How to check it yourself

```sh
make test            # import, 5 scene boots, unit, property, smoke, traversal (zero warnings)
make learn           # C++ learning-track lessons (Catch2, pinned seed)
make tools-test      # Python tool tests (Hypothesis) and audio checks
make shots           # 13 viewpoints + HUD set at 1080p, with strict image stats (window)
make profile         # frame times + master-bus peak (window)
make renderer-check  # each environment feature visibly changes the frame (window)
make docs            # MkDocs site into site/
make hooks           # once: pre-commit secret and personal-info scan
```

## Verified

| Area | Result | Spec |
| --- | --- | --- |
| Tests | `make test` passes with zero errors or warnings; title + 4 scenes boot headless and windowed | VS-1, VS-2 |
| Renderer | Compatibility (GL 4.6, Mesa Intel RPL-U). Tonemap, glow, adjustments, fog, fog-over-sky, sky shader, MSAA 2x and the moon shadow all measurably change the frame; no feature needed replacing | REN-1, REN-5 |
| Lights | Max 28 omni per scene (cap 64); only the moon casts shadows; per-object cap raised 12 -> 16 so no surface drops a light (only thin trims do) | REN-2..4 |
| Look | No shot blown (<1%) or crushed (<20%); stained glass shows 6 jewel hues close and far with 0% clipped; flames are the brightest feature in warm local pools | LOOK-1..6 |
| HUD | Crosshair readable at 720p and 1080p and never names a ghost behind a solid; notices and subtitles stack and never overlap; subtitles hold 2.5 s + 60 ms/char | HUD-1..5, AUD-7 |
| Traversal | Bots using only keys complete the Prologue (10.8 s) and the Orrery Wing (27.4 s); falls return to a checkpoint or restart the heist; shifting never traps the player | TRV-1..8 |
| Audio | Loops seamless, nothing clips (peak < -0.3 dBFS); hum pitch tracks `w`; grind follows moving spans; footsteps only on the ground; one landing per landing; master peak -1.0 dBFS in the worst coincident burst | AUD-1..6 |
| Performance | Gallery 9.3 ms avg / 13.4 ms p95 (108 fps); Orrery chamber 5.6 ms (179 fps) | PERF-1, PERF-2 |
| Quality | Unit, seeded property (mutation-checked), Hypothesis and Catch2 property tests; pre-commit leak scan; full-history scan clean | QA-1..4, SEC-1, SEC-2 |

## Changed, and why

- **Shifting while touching a wall froze Q/E.** Already-solid blocks next to the
  player blocked every shift, and the overlap test used a box, so the capsule's
  empty corners counted. Now only blocks that would newly become solid block a
  shift, tested against a vertical cylinder. Found by the traversal bot.
- **HUD overlap and fast subtitles.** Notices and subtitles now stack upward
  with a gap; subtitles hold 2.5 s + 60 ms per character.
- **Crosshair** text enlarged with a heavier outline, and the ray stops at the
  first solid surface, so it never describes a ghost behind a wall.
- **Look.** Flames are emissive (bloom as the brightest point); dust motes keep
  billboard scale (specks, not discs); the light cap fix above.
- **Audio.** A hard limiter on Master (ceiling -1 dB) stops rare coincident
  one-shots from clipping (+0.4 dBFS before). Tests listen through a new
  `played` signal on the audio director.
- **Tooling.** Capture, image stats, contact sheets, light audit, profile,
  renderer check, audio check; UIDs from `make art` are canonical.
- **Project.** Git history from scratch, specs, CI and docs, a C++ learning
  track, local `grill-me` and `spec-loop` skills.

## Risks

- **Level 3 spawn:** the West Warden patrols x 2..6 at `w` 0.45..1.6 through the
  spawn slice, turns back after about 3.6 s, and sees 8 m. A player still reading
  the briefing can be caught at once, which loops restarts.
- **Draw calls:** the gallery issues about 2,900 draw calls (every trim and prop
  is its own mesh). It is fine now (p95 13.4 ms) but is the first thing to
  break as rooms get richer. Merge static decoration per material.
- **CI and Pages are unrun.** The workflows are written and the Godot download is
  checksum-pinned, but they first run on the first push. The gitleaks binary was
  not run locally; a pattern scan of the full history was.
- **Audio mix is unheard.** Levels are measured, not listened to.
- **Level geometry lives in `main.gd` builders** (about 6,000 lines). Level
  design work will be slow until layout becomes data (009 "Approach").

## Decisions needed

1. **Orrery Wing difficulty (TRV-9).** The bot needs 27 s with perfect timing.
   That suggests 3-6 minutes for a careful new player, under the 5-10 minute
   target. Options: accept it as a short optional wing; add a third tide
   crossing; or narrow the stone/island overlap window. Needs a human playtest.
2. **Level 3 warden at spawn:** delay the West Warden's first patrol until the
   player moves, or move the patrol out of the spawn slice.
3. **Calibration jump** needs a mid-air shift (stairs A/B share only 0.10 of
   `w`). That is fine as a skill gate, but it is the first jump of the game.
   Keep it, or widen the overlap and teach the mid-air shift later?
4. **Prologue as a hub (009).** Is rebuilding the Prologue around a central chart
   hall under the Bell the right direction for the Keep?

## Next milestone, in priority order

1. **Level design (009):** paper room graphs for the Prologue as a hub with
   loops, shortcuts and landmarks; grill them; move layout to data; rebuild.
2. **Arrival (M2):** cut the opening text wall and the permanent control
   panels. First shift inside 60 s, taught by space, not text.
3. **4D-native feel (M3):** `w` audible and visible without the gauge.
4. **Adversaries (M5):** wardens with a belief over Sera's slice and planned
   patrols, tuned against the traversal bots.
5. **Devlog (PUB-4):** say in the README that this is a Claude-assisted
   experiment, and add a dated devlog to the docs site.
6. Merge static decoration meshes (draw calls); human audio listening pass.

## Regenerating art and audio

`make art` (python3, numpy, scipy, pillow, playwright + Chromium). The
generators in `tools/` are the source of truth; commit their output.
