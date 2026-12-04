# 000 Vision: a full, immersive game in four dimensions

North star: **you are Alis Coxwell, and the fourth dimension is a place you
live in, not a mechanic you operate.** Every system (space, light, sound, story,
interface) speaks `w`. The player should leave able to *think* in slices.

## Pillars

1. **Arrival.** The player is brought into the world, not briefed about it.
   The first minutes are diegetic: the Seamfinder lens boots, the Keep is seen
   before it is explained, and the first shift is learned by doing it.
2. **4D-native perception.** You can *feel* where you are in `w` without reading
   a number: the hum's pitch, the ghosts' glow, the wrist lens, the light.
   Each place teaches one distinct 4D idea (slice, drift, shear, hypersphere,
   rotation, projection) and later places combine them.
3. **One fiction.** The HUD is the goggle lens, the radio is the client, the
   records are the surveyors, the architecture is the puzzle. Nothing speaks in
   a voice outside the world.
4. **A whole game.** Chapters connect into one heist with an arc, an ending,
   and the comforts of a finished game (options, continue, accessibility).
5. **Mood board fidelity.** Every scene is judged against `assets/moodboard.png`
   (Tide-Gothic Cartography): deep slate and saltstone, worn brass, jewel glass,
   warm local lantern pools, teal ghost geometry. Measured by [003](003-look.md).
6. **Real mathematics, honestly used.** The 4D geometry is exact (rotations in
   planes, hypersphere slices, projection), and the adversaries are genuine
   agents (belief, planning, learning), not scripted paths dressed up. Fun is
   balanced against realism, and the realism is something a player can learn.

## Milestones (chunks)

Each milestone is small enough to finish and verify, and leaves the game
playable. Exit criteria are measurable where possible.

| Milestone | Goal | Exit criteria |
| --- | --- | --- |
| M1 Verified slice | The Prologue + Orrery Wing run, look right, and are proven beatable. | [001](001-vertical-slice.md) VS-1..VS-7 |
| M2 Arrival | The first three minutes bring the player into the Keep and into `w`. | No on-screen text block over 2 lines before the first player-made shift; the full control list is shown on demand (H / first use), not permanently; first shift happens within 60 s in a scripted run; playtest: new player shifts unprompted. |
| M3 4D-native feel | `w` is perceptible without the gauge. | Hum pitch, ghost glow, wrist lens tint and fog tint all vary with `w` (tested); each chapter introduces one named 4D idea and reuses an earlier one; playtest: player predicts what a shift changes before doing it. |
| M4 Whole game | One continuous heist. | Title -> Prologue -> L1 -> L2 -> L3 -> ending, with continue/save, options (volume, brightness, sensitivity), and a written ending beat. |
| M5 Adversaries and deep puzzles | People to avoid who reason in 4D, and puzzles with real depth. | Wardens are partially-observing agents: they cannot see `w` directly and keep a belief over Alis's slice (particle filter over (x, z, w), updated from sight lines and the seam hum's audible pitch); patrols are planned (value iteration or MCTS over the slice graph) and can be tuned with RL against the traversal bot. Puzzles use non-commuting plane rotations (the Orrery as an SO(4) alignment puzzle), hypersphere and tesseract cross-sections, and projection shadows. Property tests prove the maths (rotations orthonormal, Bellman backups contract, belief stays a distribution). |
| M6 Polish | Finished feel. | 60 fps on the reference iGPU, accessibility pass (subtitle size, colour-blind-safe slice cues), audio mix sign-off. |

## The feedback loop

Every chunk runs the same loop, and nothing skips a step:

1. **Spec.** Write the requirement with its evidence before building (`specs/`).
2. **Build** the smallest version that can be judged.
3. **Evidence.** Automated: `make test` (behaviour), `make shots` + stats (look),
   scripted-run metrics (time to first shift, seconds of text on screen).
   Human: a short playtest note in `specs/playtests/` (where they hesitated,
   what they predicted), without coaching.
4. **Review** against the pillars; mark the spec `verified`, or amend it.
   Choices that are design rather than bugs go to `HANDOFF.md` "Decisions needed".

The loop is the unit of progress: a milestone is done when its specs are all
`verified` and the last playtest found nothing that contradicts a pillar.

## Current gaps (observed in M1 shots, 2026-12-01)

- The opening is reading, not arriving: a 5-line briefing notice over a HUD
  that permanently lists every control in two panels. (M2)
- `w` is legible mainly through the gauge and crosshair text; the world's own
  response to `w` is strong in the Orrery and Bell's Throat but absent in the
  gallery's light and sound. (M3)
