# Handoff

Status on 2026-12-02 (overnight run toward [specs/010](specs/010-sellable-prologue.md)):
**the Prologue is now the hub, end to end.** `make godot` goes from the title onto
the Keep's roof; the heist runs through the Keep's rooms to the sea gate. A warden
hunts Sera by belief over `w`, and the maths behind both is taught in C++ lessons
and on the docs site. PRO-1..6 and PRO-8 are verified (PRO-4 dressing passes
the strict shot statistics). PRO-7 (60 fps) holds on average but not every frame.

## Play this build (about 10 minutes)

```sh
make godot
```

Or in a browser: the docs site's **Play in the browser** page runs the latest
`main` (WebGL 2, single-threaded export; `make web` builds it locally).

1. **Arrive.** You start on the clerestory roof at night. Look around: the Keep's
   spires, the Fourfold Rose on the bell loft, the jewel clerestory at your
   side. One pane is teal tide-glass. Press **E** near it and walk through.
2. **Calibrate.** Down the glaziers' ledge stair to the gallery. Find the slice
   that opens the partition, climb the slice stairs, take the gallery seal.
   **That wakes the Lamplighter.**
3. **The Orrery is required.** West, through the annex door, across the tide
   crossings, read all five lecterns (**F**). The Orrery opens a fold beneath
   its tesseract that returns you to the Chart Hall balcony.
4. **The Bell.** From the broken bay in the balcony's rail, leap and shift up
   the three slice steps around the Bell, into the loft. Climb the Bell's
   Throat (the hypersphere) and shift to its centre for the second seal.
5. **The Heart.** Drop through the oculus. Both seals dissolve the vault's
   ward. Take the Folded Heart.
6. **Out.** The service door (opened by the Heart) leads down to the tide
   engine and the sea gate. Shift high (**w 6.7+**) and walk into the fold.

**The Lamplighter** walks the Chart Hall, vault, service run, tide engine and
sea gate. If you see its sight cone lighting the floor, you are in its slice;
out of its slice it is a teal ghost and cannot see you. It hears your hum
(louder while you shift), keeps a belief over where you are, and slowly retunes
its lantern toward the `w` it believes you are at. Caught, you are folded back
to the gallery with your progress kept. **H** shows the controls and the full
brief.

## Feedback wanted

- **Arrival:** did the hatch teach the shift without words? Did the roof and
  the Rose feel like Vesperglass Keep?
- **The Lamplighter:** too easy, too hard, or unfair? Could you tell when you
  were in its slice? Did hiding in `w` feel like a skill?
- **The return fold** (Orrery to balcony): earned, or a jarring teleport?
- **The Bell climb:** could you read the three steps from the balcony?
- **Rooms open to the sky:** every hub room is roofless (as in the whitebox).
  Gothic vaults over the hall and tide engine are the obvious next look pass.
  Want them?
- **Lens HUD:** is one line pointing at **H** enough, or do you miss the list?

## Overnight, in commits

| Commit | What |
| --- | --- |
| `feat(levels): wire the hub's gates, relics and return fold` | Seal, Heart and Orrery wards; the Bell climb; the return fold; a hub bot route |
| `feat(levels): make the hub the prologue with a roof arrival and a lens hud` | Title -> hub; roof arrival through the tide-glass hatch; controls moved to the field log; tool panel only in use; the corridor kept as a test fixture |
| `feat(levels): give the keep a gothic exterior and dress the hub's rooms` | Buttresses, pinnacles, merlons, warm lancets, a rock plinth, the Rose facade; dressed tide engine, sea gate, vault, balcony, loft ([before/after](shots/contact_06_keep_exterior_and_rooms.jpg)) |
| `perf: bake the hub's static dressing into one mesh per material` | Gallery draws 3,176 -> 1,785 |
| `feat(agents): add the lamplighter...` and `wake the lamplighter...` | The belief warden ([ADR 0008](docs/adr/0008-belief-warden.md)) |
| `docs(learn): teach value iteration and belief...` | C++ lessons 08 and 09; [the maths page](docs/guides/the-maths.md) |

**Found and fixed on the way:** the previous night's hub tests were never
called by `make test` (an insertion anchored on text a comment had split; they
are in the suite now). Hub stairs had no collision under the ramp. Exterior
lancets and the Rose were first built inside the wall. A buttress stood
in front of the Rose. Sea-gate piers stood in the doorway. Every one was
caught by a capture or a test before commit.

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
| Traversal | A bot using only keys completes the hub Prologue roof to sea gate (55 s, Orrery included); wards hold until their gates open; shifting never traps the player at 13 hub points; wing falls return to the wing checkpoint | TRV-1..8, LD-2, LD-7, PRO-1, PRO-2 |
| Warden | Belief stays a distribution, Bellman backup contracts, value iteration converges (2,000 cases each, mutation-checked); unseen out of band in its cone, caught in band | PRO-5 |
| Audio | Loops seamless, nothing clips (peak < -0.3 dBFS); hum pitch tracks `w`; grind follows moving spans; footsteps only on the ground; one landing per landing; master peak -1.0 dBFS in the worst coincident burst | AUD-1..6 |
| Performance | Hub, after the bake: gallery 12.1 ms avg / 17.7 p95 (82 fps), roof 91 fps, Chart Hall 14.9 / 17.4 (67 fps), Orrery 130 fps | PERF-1, PERF-2, PRO-7 |
| Quality | Unit, seeded property (mutation-checked), Hypothesis and Catch2 property tests; pre-commit leak scan; full-history scan clean | QA-1..4, SEC-1, SEC-2 |

## Changed in M1, and why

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
- **Frame pacing:** two moon cascades and trimmed candle tails bought about
  1 ms indoors, but p95 is still 16-18 ms when the laptop is hot, so 60 fps is
  not held every frame. Triangles and draw-call splitting are ruled out by
  measurement (spec 010 "PRO-7 findings"); the cost is per-pixel candlelight.
  The next step is a lighting decision (see Decisions needed).
- **The corridor Prologue lives on as a test fixture**
  (`tests/fixtures/prologue_corridor.tscn`) because ~60 smoke checks still
  assert its set pieces. Port what matters to the hub, then delete it and its
  builders from `main.gd`.
- **The warden is untuned.** Band 0.6, retune 0.45 w/s, hearing 7/11 m are
  first guesses; route proofs run with it off.
- **Pages must be switched on once.** After the first push, CI's Godot, C++,
  leak-scan (gitleaks, full history) and docs build jobs pass; the deploy step
  is refused until Settings > Pages > Source is set to "GitHub Actions".
- **The browser build is slower than native.** WebGL 2 in a tab costs more
  than the desktop build, and PRO-7 already misses 60 fps on some frames.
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
4. **Lamplighter pacing:** it wakes when the first seal is taken. Earlier (from
   the start) or later (only after the Heart, for a tense escape)?
5. **Candlelight budget (PRO-7):** every candelabrum has its own light, and
   each costs on every pixel it touches. Option A: one key light per cluster
   of candles (fewer, warmer pools; a look change). Option B: bake the static
   rooms' light (a LightmapGI pass; the build gets slower, the look gets
   softer bounce). Option C: accept about 55-60 fps on this laptop for now.
6. ~~Prologue as a hub~~ decided: compact hub, arrival through the roof, the
   Orrery a required knowledge gate (see 009 Decisions).

## Next milestone, in priority order

1. **Playtest the hub** and tune from it (the questions above).
2. **Vaulted ceilings** for the hall and tide engine, if wanted.
3. **Frame pacing** (PRO-7): needs the candlelight decision above.
4. **Retire the corridor** fixture and its builders.
5. **M5:** tune the Lamplighter's patrol by RL against the traversal bot; the
   Orrery as an SO(4) alignment puzzle; lessons for both.
6. **4D-native feel (M3):** `w` audible and visible without the gauge.

**Branches from now on** ([ADR 0009](docs/adr/0009-feature-branches-and-local-gates.md)):
work lands on a feature branch, `git push -u origin <branch>`, a pull request,
and a squash merge once CI is green. The pre-push hook runs `make ci` and
refuses direct pushes to `main`; for the one-time push of the hook commit
itself: `VESPERGLASS_PUSH_MAIN=1 git push origin main` (all checks still run).
Two one-time GitHub settings, both free on a public repo:
Settings > Pages > Source: **GitHub Actions** (the docs deploy 404s until
then), and Settings > Rules > a ruleset on `main` requiring a pull request and
the `ci` checks (`godot`, `cpp`, `python`, `leaks`) and the docs `build`.

## Regenerating art and audio

`make art` (python3, numpy, scipy, pillow, playwright + Chromium). The
generators in `tools/` are the source of truth; commit their output.
