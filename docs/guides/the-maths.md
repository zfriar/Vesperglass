# The maths of Vesperglass

Everything in the game that looks like magic is mathematics you can learn.
Each idea below has a lesson in the C++ learning track (Catch2 tests that
teach by asserting) and a place in the Godot game where you can feel it.
Lessons live in `prototype/cpp-console/tests/lessons/` and run with
`make learn`; one lesson runs with
`./prototype/cpp-console/build/lessons "[lesson-08]"`.

## Four dimensions

| Idea | In one sentence | Lesson | In the game |
| --- | --- | --- | --- |
| A fourth coordinate | A point in 4D is `(x, y, z, w)`; Sera lives at one `w` at a time. | 01 vectors | `current_w` and the Seamfinder gauge |
| Slices | You see the 3D cross-section of the world at your `w`; a block is solid only if your `w` is inside its band. | 03 slices | `SliceBlock.w_intersects`; the roof's tide-glass hatch |
| Rotation in planes | 4D has six rotation planes, and rotations in different planes do not commute. | 02 rotation, 07 properties | The Orrery's tesseract |
| Hyperspheres | A slice of a 4-ball is a 3-ball whose radius is `sqrt(R² - (w - w₀)²)`: shift and the dome grows or shrinks. | 04 hypersphere | The Bell's Throat in the loft |
| Moving in 4D | Move, then resolve collisions one axis at a time; a shift in `w` is a fourth pass that must never leave a solid inside you. | 05 collision | `_try_shift_w`; the shift-sweep tests |

## The Lamplighter's mind

| Idea | In one sentence | Lesson | In the game |
| --- | --- | --- | --- |
| Belief | The warden cannot see `w`, so it keeps a probability distribution over where Sera might be, as weighted particles. | 09 belief | `agents/belief.gd` |
| Bayes' rule | Every observation multiplies each guess's weight by how well it explains what happened, then weights are renormalized. Not seeing and not hearing count too. | 09 belief | Sight, the lit empty cone, the hum, silence |
| Resampling | When a few guesses carry all the weight, copy them and drop the rest. | 09 belief | `ParticleBelief.resample` |
| Markov decision process | Rooms are states, moves are actions, and arriving where Sera probably is pays reward. | 08 value iteration | `agents/patrol_planner.gd` |
| Value iteration | Back up `V(s) = max_a r(a) + γ V(a)` until it stops changing. With `γ < 1` the backup is a contraction, so it always converges. | 08 value iteration | The warden picks its next room every second |

## Proof, not promises

The same claims are checked by property tests on thousands of generated cases:

- a slice block never becomes solid inside the player;
- the belief stays a probability distribution, inside the rooms, whatever it
  is told;
- the Bellman backup shrinks distances by at least `γ`;
- value iteration ends at its fixed point.

They live in `tests/property_test.gd` (Godot) and the `[property]` lessons
(C++). Each was checked by breaking the code on purpose and watching it fail.

## Where it goes next

Milestone M5 adds learning: tuning the warden's patrol by reinforcement learning
against the traversal bot, and an Orrery puzzle built on non-commuting
rotations. Each will arrive with its lesson.
