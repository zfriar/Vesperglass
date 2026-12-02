// LESSON 03: hyperrectangles and slices
//
// Concept: a Box4 is a range on each of four axes. Two boxes touch only if their
// ranges overlap on ALL four axes. So a wall can stand exactly where you are in
// x, y and z, and still not be there, because it lives at another w. That is
// the whole game: shifting w changes which walls exist.
//
// Read: game.h (Range, Box4::overlapsAxis, Box4::overlaps, box()).
// In the Godot game: SliceBlock.w_intersects / overlaps_player_at in slice_block.gd.
//
// Exercise: write `bool visibleAt(const Box4&, float w)` that says whether a box
// appears in the slice at w, and test it at both ends of its range (open bounds).

#include "game.h"

#include <catch2/catch_test_macros.hpp>

namespace {
// A 0.6-wide thief standing at the origin in slice w = 0.5.
const Box4 kThief = box({-0.3f, 0.3f}, {0.0f, 1.6f}, {-0.3f, 0.3f}, {0.2f, 0.8f});
}  // namespace

TEST_CASE("A wall in your slice blocks you", "[lesson-03]") {
    const Box4 wall = box({-1.0f, 1.0f}, {0.0f, 3.0f}, {-0.1f, 0.1f}, {0.0f, 2.0f});
    CHECK(kThief.overlaps(wall));
}

TEST_CASE("The same wall at another w is not there", "[lesson-03]") {
    const Box4 wall = box({-1.0f, 1.0f}, {0.0f, 3.0f}, {-0.1f, 0.1f}, {3.0f, 6.0f});
    CHECK(kThief.overlapsAxis(wall, X));
    CHECK(kThief.overlapsAxis(wall, Y));
    CHECK(kThief.overlapsAxis(wall, Z));
    CHECK_FALSE(kThief.overlapsAxis(wall, W));
    CHECK_FALSE(kThief.overlaps(wall));  // one missing axis is enough
}

TEST_CASE("Touching faces do not count as overlap", "[lesson-03]") {
    // Ranges are open: standing exactly on a floor's top face is not "inside" it.
    const Box4 floor = box({-5.0f, 5.0f}, {-1.0f, 0.0f}, {-5.0f, 5.0f}, {0.0f, 8.0f});
    CHECK_FALSE(kThief.overlaps(floor));
}
