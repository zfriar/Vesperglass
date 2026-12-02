// LESSON 05: moving and colliding, one axis at a time
//
// Concept: World::step moves the player along one axis, resolves any overlap by
// snapping flush to the face it hit, then does the next axis. Doing axes
// separately is what lets you slide along walls, and it works unchanged in 4D:
// w is just a fourth pass. Gravity pulls on y; jumping sets an upward speed.
//
// Read: game.cpp (World::step, resolveAgainstBox, respawn).
// In the Godot game: CharacterBody3D handles x/y/z; _try_shift_w refuses a w
// step that would put a solid inside the player.
//
// Exercise: the jump apex is v^2 / (2g) = 11^2 / 50 = 2.42. Add a test that a
// 2.3-high ledge is reachable and a 2.6-high one is not.

#include "game.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <algorithm>

namespace {
constexpr float kDt = 1.0f / 60.0f;

World flatWorld() {
    World world;
    world.solids.push_back(box({-20.0f, 20.0f}, {-1.0f, 0.0f}, {-20.0f, 20.0f}, {0.0f, 8.0f}));
    world.spawn = {-0.3f, 0.0f, -0.3f, 0.2f};
    world.player.box = box({-0.3f, 0.3f}, {0.0f, 1.6f}, {-0.3f, 0.3f}, {0.2f, 0.8f});
    return world;
}

void run(World& world, const Input& input, int frames) {
    for (int i = 0; i < frames; ++i) world.step(input, kDt);
}
}  // namespace

TEST_CASE("Standing on a floor stays grounded", "[lesson-05]") {
    World world = flatWorld();
    run(world, {}, 30);
    CHECK(world.player.grounded);
    CHECK(world.player.box.min.y == Catch::Approx(0.0f).margin(1e-4));
}

TEST_CASE("A jump rises about v^2 / 2g and lands again", "[lesson-05]") {
    World world = flatWorld();
    run(world, {}, 2);
    Input jump;
    jump.jump = true;
    world.step(jump, kDt);
    float apex = 0.0f;
    for (int i = 0; i < 120; ++i) {
        world.step({}, kDt);
        apex = std::max(apex, world.player.box.min.y);
    }
    CHECK(apex == Catch::Approx(2.42f).margin(0.15f));  // discrete steps undershoot slightly
    CHECK(world.player.grounded);
}

TEST_CASE("Shifting w into a solid is stopped at its face", "[lesson-05]") {
    World world = flatWorld();
    // A block that fills the player's x/y/z but only exists from w = 1.5 upwards.
    world.solids.push_back(box({-1.0f, 1.0f}, {0.0f, 3.0f}, {-1.0f, 1.0f}, {1.5f, 3.0f}));
    Input shift;
    shift.w = 1.0f;
    run(world, shift, 60);
    CHECK(world.player.box.max.w == Catch::Approx(1.5f).margin(1e-4));
}

TEST_CASE("A wall at another w lets you walk straight through", "[lesson-05]") {
    World world = flatWorld();
    world.solids.push_back(box({1.0f, 1.4f}, {0.0f, 3.0f}, {-2.0f, 2.0f}, {4.0f, 6.0f}));
    Input walk;
    walk.x = 1.0f;
    run(world, walk, 30);  // 6 m/s for 0.5 s
    CHECK(world.player.box.min.x > 1.4f);
}

TEST_CASE("Falling out of the world respawns you", "[lesson-05]") {
    World world;
    world.spawn = {0.0f, 5.0f, 0.0f, 0.0f};
    world.player.box = box({0.0f, 0.6f}, {5.0f, 6.6f}, {0.0f, 0.6f}, {0.0f, 0.6f});
    run(world, {}, 120);
    CHECK_FALSE(world.events.empty());
    CHECK(world.player.box.min.y > -8.0f);
}
