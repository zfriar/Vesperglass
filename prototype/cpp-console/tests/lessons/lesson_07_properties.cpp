// LESSON 07: properties, or what must always be true
//
// Concept: an example test checks one case you thought of. A property test
// states a rule ("rotation never changes length") and checks it on hundreds of
// generated cases, including ones you would never think of. When it fails,
// the seed reproduces the exact case. CTest runs these with a pinned seed
// (see CMakeLists.txt); try `./build/lessons "[lesson-07]" --rng-seed 1`.
//
// Read: vec4.h (rotateInPlane), game.cpp (World::step).
// In the Godot game: tests/property_test.gd checks the slice rules the same way.
//
// Exercise: rotations in the XW and ZW planes do not commute. Find the smallest
// angle where the difference exceeds 0.1, and explain why the Orrery puzzle
// in milestone M5 depends on this.

#include "game.h"
#include "vec4.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/generators/catch_generators_adapters.hpp>
#include <catch2/generators/catch_generators_random.hpp>

#include <random>

TEST_CASE("Rotations in one plane compose by adding angles", "[lesson-07][property]") {
    const float a = GENERATE(take(100, random(-6.3f, 6.3f)));
    const float b = GENERATE(take(5, random(-6.3f, 6.3f)));
    const Vec4 v{0.7f, -1.1f, 0.4f, 2.0f};
    const Vec4 twice = rotateInPlane(rotateInPlane(v, X, W, a), X, W, b);
    const Vec4 once = rotateInPlane(v, X, W, a + b);
    CHECK(length(twice - once) == Catch::Approx(0.0f).margin(1e-4));
}

TEST_CASE("Rotation preserves the dot product (it is orthogonal)", "[lesson-07][property]") {
    const float angle = GENERATE(take(200, random(-6.3f, 6.3f)));
    const Vec4 a{0.3f, 1.0f, -0.5f, 0.8f};
    const Vec4 b{-1.2f, 0.2f, 0.9f, 0.1f};
    CHECK(dot(rotateInPlane(a, Y, W, angle), rotateInPlane(b, Y, W, angle))
          == Catch::Approx(dot(a, b)).margin(1e-4));
}

TEST_CASE("Rotations in different planes do not commute", "[lesson-07][property]") {
    // Not a for-all property: an existence claim. A quarter turn is enough.
    const Vec4 v{1.0f, 0.0f, 0.0f, 0.0f};
    const float q = 1.5707963f;
    const Vec4 xwThenZw = rotateInPlane(rotateInPlane(v, X, W, q), Z, W, q);
    const Vec4 zwThenXw = rotateInPlane(rotateInPlane(v, Z, W, q), X, W, q);
    CHECK(length(xwThenZw - zwThenXw) > 0.5f);
}

TEST_CASE("After any inputs, the thief never ends a step inside a solid", "[lesson-07][property]") {
    // Random walls on a floor, random inputs (including w shifts) for two seconds.
    const auto seed = GENERATE(take(60, random(0u, 1000000u)));
    std::mt19937 rng(seed);
    std::uniform_real_distribution<float> unit(-1.0f, 1.0f);

    World world;
    world.solids.push_back(box({-12.0f, 12.0f}, {-1.0f, 0.0f}, {-12.0f, 12.0f}, {0.0f, 8.0f}));
    for (int i = 0; i < 6; ++i) {
        const float x = unit(rng) * 8.0f;
        const float z = unit(rng) * 8.0f;
        const float w = 4.0f + unit(rng) * 3.0f;
        world.solids.push_back(box({x - 0.5f, x + 0.5f}, {0.0f, 2.5f}, {z - 0.5f, z + 0.5f}, {w - 0.8f, w + 0.8f}));
    }
    world.spawn = {-0.3f, 0.0f, -0.3f, 0.2f};
    world.player.box = box({-0.3f, 0.3f}, {0.0f, 1.6f}, {-0.3f, 0.3f}, {0.2f, 0.8f});
    // Start clear of every wall (discard the case otherwise).
    for (std::size_t i = 1; i < world.solids.size(); ++i) {
        if (world.player.box.overlaps(world.solids[i])) return;
    }

    for (int frame = 0; frame < 120; ++frame) {
        Input input;
        input.x = unit(rng);
        input.z = unit(rng);
        input.w = unit(rng);
        input.jump = unit(rng) > 0.8f;
        world.step(input, 1.0f / 60.0f);
        for (const Box4& solid : world.solids) {
            INFO("seed " << seed << " frame " << frame);
            REQUIRE_FALSE(world.player.box.overlaps(solid));
        }
    }
}
