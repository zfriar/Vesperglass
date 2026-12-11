# 100 C++ prototype: learning track

The console prototype in `prototype/cpp-console/` is the smallest complete model
of the game's idea (4D boxes, slices, a hypersphere hill, axis-by-axis
collision). It doubles as a learning track: a sequence of Catch2 lessons that
each teach one concept by asserting it, in the order you would learn it.

| ID | Requirement | Evidence | Status |
| --- | --- | --- | --- |
| CPP-1 | The prototype builds with CMake (>= 3.16, C++17) with `-Wall -Wextra -pedantic` and no warnings; CI builds with `-Werror`. | `make learn WERROR=ON` (CI) | verified |
| CPP-2 | Catch2 v3 is found locally or fetched at a pinned tag (v3.7.1); no other third-party code. | `CMakeLists.txt` | verified |
| CPP-3 | Lessons run under CTest and pass: 01 vectors, 02 rotation in planes, 03 hyperrectangles and slices, 04 the hypersphere hill, 05 collision and movement, 06 the level, 07 property-based tests (pinned seed), 08 value iteration, 09 particle belief and batched evidence (both mirror the Lamplighter and the kites in `agents/`), 10 drift and shear (golden values shared with `tests/unit_test.gd`). | `make learn` | verified |
| CPP-4 | Every lesson opens with the concept, where it lives in the prototype and in the Godot game, and an exercise to try. | review of `tests/lessons/` | verified |
| CPP-5 | The original `make prototype`, `prototype-run`, `prototype-demo`, `prototype-lab` and `prototype-test` targets keep working. | `make prototype-test` | verified |
| CPP-6 | Build output lives in `prototype/cpp-console/build/` and is never committed (goldfish). | `.gitignore` | verified |
