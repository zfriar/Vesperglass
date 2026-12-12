# The math of Vesperglass

Everything in the game that looks like magic is mathematics you can learn.
Each idea below has a lesson in the C++ learning track: Catch2 tests that
teach by asserting. Each idea also has a place in the Godot game where you can
feel it.
Lessons live in `prototype/cpp-console/tests/lessons/` and run with
`make learn`; one lesson runs with
`./prototype/cpp-console/build/lessons "[lesson-08]"`.

## Four dimensions

| Idea | In one sentence | Lesson | In the game |
| --- | --- | --- | --- |
| A fourth coordinate | A point in 4D is `(x, y, z, w)`; Alis lives at one `w` at a time. | 01 vectors | `current_w` and the Seamfinder gauge |
| Slices | You see the 3D cross-section of the world at your `w`; a block is solid only if your `w` is inside its band. | 03 slices | `SliceBlock.w_intersects`; the roof's tide-glass hatch |
| Rotation in planes | 4D has six rotation planes, and rotations in different planes do not commute. | 02 rotation, 07 properties | The Orrery's tesseract |
| Hyperspheres | A slice of a 4-ball is a 3-ball whose radius is `sqrt(R² - (w - w₀)²)`: shift and the dome grows or shrinks. | 04 hypersphere | The Bell's Throat in the loft |
| Moving in 4D | Move, then resolve collisions one axis at a time; a shift in `w` is a fourth pass that must never leave a solid inside you. | 05 collision | `_try_shift_w`; the shift-sweep tests |
| Shear | A block slanted in 4D: its position in space is a linear function of `w`, `offset = shear × (w − w_min)`, with `w` held inside the band, so shifting slides it and carries you. | 10 drift and shear | `SliceBlock.shear_offset`; the Orrery's spans, Level One's ink span |
| Drift | A block's `w`-band moves over time, `w_min(t) = w_min + A sin(2πt / T + φ)`: the slice it exists in is a tide. | 10 drift and shear | `SliceBlock.w_range_at`; the tide stone, span two, the tide sluice |

## The tools

| Idea | In one sentence | Lesson | In the game |
| --- | --- | --- | --- |
| A hypersphere's reach | The Lure is a 4-ball: in each slice it is a ball of radius `sqrt(R² - (w - w₀)²)`, so it reaches a band of slices, and as it sinks through `w` the band moves. | 04 hypersphere | `levels/hypersphere.gd`; the Lure bay |
| Non-commuting rotations | A quarter turn in the `xw` plane then the `zw` plane is not the same as the other order: turns that share an axis do not commute. | 02 rotation, 07 properties | `levels/rotor.gd`; Level Three's rotor cradle |
| A turn keeps length | A rotation does not change a vector's length, so a cradle can only send its block to points at the same distance from the pivot. The Fold step starts at (-2, 0, 4, 5), length √45. "5 east, 4 north" is length √41, so no turn gets there: Z Z Z gives (5, 0, 4, 2), and the step is 2 far. The plate's test checks that each goal is reachable. | 02 rotation | `Rotor.quarter`; `FOLD_WANT`; `tests/demo_smoke.gd` |

## The Lamplighter's mind

| Idea | In one sentence | Lesson | In the game |
| --- | --- | --- | --- |
| Belief | The warden cannot see `w`, so it keeps a probability distribution over where Alis might be, as weighted particles. | 09 belief | `agents/belief.gd` |
| Bayes' rule | Every observation multiplies each guess's weight by how well it explains what happened, then weights are renormalized. Not seeing and not hearing count too. | 09 belief | Sight, the lit empty cone, the hum, silence |
| Resampling | When a few guesses carry all the weight, copy them and drop the rest. | 09 belief | `ParticleBelief.resample` |
| Batching evidence | `n` misses multiply a guess by `factor^n`, so they can be applied at once; a sighting's likelihood has a floor (`floor + exp(...)`), so sightings cannot. | 09 belief | `agents/wrack_kite.gd` (20 Hz updates) |
| Markov decision process | Rooms are states, moves are actions, and arriving where Alis probably is pays reward. | 08 value iteration | `agents/patrol_planner.gd` |
| Value iteration | Back up `V(s) = max_a r(a) + γ V(a)` until it stops changing. With `γ < 1` the backup is a contraction, so it always converges. | 08 value iteration | The warden picks its next room every second |

## Proof, not promises

The same claims are checked by property tests on thousands of generated cases:

- a slice block never becomes solid inside the player;
- the Lure's section matches the formula, and plane rotations stay
  orthonormal and do not commute when their planes share an axis;
- the belief stays a probability distribution, inside the rooms, whatever it
  is told;
- the Bellman backup shrinks distances by at least `γ`;
- value iteration ends at its fixed point.

They live in `tests/property_test.gd` (Godot) and the `[property]` lessons
(C++). Each was checked by breaking the code on purpose and watching it fail.

## Golden values

Drift and shear are exact functions, so the game and the C++ model must give
the same numbers. `tests/golden/motion.txt` holds inputs and the expected
outputs. Two tests read the same file:

1. C++ lesson 10 checks `motion.h` to 1e-9.
2. `tests/unit_test.gd` checks `SliceBlock.w_range_at` and
   `SliceBlock.shear_offset` to 1e-5 (Godot vectors are single precision).

If you change the formula on one side only, one of the two tests fails.

## Where it goes next

Milestone M5 adds learning: tuning the warden's patrol by reinforcement learning
against the traversal bot. The rotor cradle uses non-commuting rotations,
and lessons 02 and 07 teach them.
