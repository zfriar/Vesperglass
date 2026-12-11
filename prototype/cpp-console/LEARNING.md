# Learning track: four dimensions in ten lessons

The console prototype is the smallest complete model of Vesperglass. Each
lesson in `tests/lessons/` is a Catch2 file that teaches one idea by asserting
it. Read the header comment, read the code it points to, run it, then do the
exercise at the top by adding your own `TEST_CASE`.

```sh
make learn                                   # configure, build, run every lesson
./prototype/cpp-console/build/lessons "[lesson-03]"   # run one lesson
```

| Lesson | Idea | Prototype code | Godot counterpart |
| --- | --- | --- | --- |
| 01 vectors | A 4D point is one more number | `vec4.h` | `current_w` in `main.gd` |
| 02 rotation | Rotate in a plane; six planes in 4D | `rotateInPlane` | the Orrery tesseract |
| 03 slices | Boxes touch only if all four ranges overlap | `Box4` | `SliceBlock.w_intersects` |
| 04 hypersphere | A slice of a 4-ball is a dome that grows and shrinks | `Dome::topAt` | the Bell's Throat |
| 05 collision | Move and resolve one axis at a time; w is a fourth pass | `World::step` | `_try_shift_w` |
| 06 level | A level is data you can check | `buildLevel` | `_add_block` vs. decoration |
| 07 properties | State a rule, check it on generated cases | `rotateInPlane`, `World::step` | `tests/property_test.gd` |
| 08 value iteration | Plan by backing up value until it stops changing (a contraction) | `agents.h`: `backup`, `valueIteration` | `agents/patrol_planner.gd` (the Lamplighter's rounds) |
| 09 belief | Track what you cannot see: particles, Bayes' rule, resampling; which evidence batches | `agents.h`: `Belief` | `agents/belief.gd` (the Lamplighter's belief over w); `agents/wrack_kite.gd` (batched at 20 Hz) |
| 10 drift and shear | A band that slides over time (a tide); a block slanted into w that carries you | `motion.h` | `SliceBlock.w_range_at`, `SliceBlock.shear_offset` |

Lesson 10 checks the golden values in `tests/golden/motion.txt`. The Godot unit
test checks the same file, so the model and the game cannot drift apart.

Warnings: the build uses `-Wall -Wextra -pedantic`. CI adds `-Werror`
(`make learn WERROR=ON`); a local `make learn` does not, so a half-done
exercise still builds.

Requires CMake >= 3.16 and a C++17 compiler. Catch2 v3 is used if installed,
otherwise fetched at the pinned tag v3.7.1. Build output lives in `build/` and
is not committed. Spec: [specs/100-cpp-learning-track.md](../../specs/100-cpp-learning-track.md).
