// LESSON 06: reading a level as data
//
// Concept: a level is lists of boxes. Only `solids` collide; `decorations` are
// what the renderer draws, and must never block. A good level is checkable:
// the thief spawns on ground, and every relic lives in a slice you can reach.
//
// Read: level.cpp (buildLevel), game.h (World).
// In the Godot game: the same split is _add_block (slice-aware, collides) vs.
// _add_visual_box / KeepArchitecture (decorative, no collision).
//
// Exercise: assert every relic has a solid directly beneath it within jump
// height in some slice it overlaps; if one fails, you have found a bug.

#include "game.h"

#include <catch2/catch_test_macros.hpp>

#include <string>

namespace {
constexpr float kWMin = 0.0f;
constexpr float kWMax = 8.0f;
}

TEST_CASE("The thief spawns standing on ground", "[lesson-06]") {
    World world = buildLevel();
    for (int i = 0; i < 60; ++i) world.step({}, 1.0f / 60.0f);
    CHECK(world.player.grounded);
    for (const std::string& event : world.events) {
        CHECK(event.find("fell out of the world") == std::string::npos);
    }
}

TEST_CASE("Every relic is inside the reachable w range", "[lesson-06]") {
    const World world = buildLevel();
    REQUIRE_FALSE(world.gems.empty());
    for (const Gem& gem : world.gems) {
        CHECK(gem.box.min.w >= kWMin);
        CHECK(gem.box.max.w <= kWMax);
    }
}

TEST_CASE("Decoration is described separately from collision", "[lesson-06]") {
    const World world = buildLevel();
    CHECK_FALSE(world.decorations.empty());
    CHECK_FALSE(world.solids.empty());
}
