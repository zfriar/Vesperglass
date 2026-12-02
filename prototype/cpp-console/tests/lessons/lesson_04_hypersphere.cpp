// LESSON 04: slicing a hypersphere
//
// Concept: a hill whose footprint is a ball in (x, z, w). Cut it at a fixed w and
// you get a 3D dome whose radius is sqrt(r^2 - dw^2): widest at the centre slice,
// shrinking to nothing at |dw| = r. Shifting w makes the hill grow and shrink
// under your feet without anything "moving".
//
// Read: game.h, Dome::topAt.
// In the Godot game: the Bell's Throat (_add_dome / _refresh_dome in main.gd),
// DOME_RADIUS 3 at DOME_W_CENTER 4.
//
// Exercise: write `float sliceRadius(const Dome&, float w)` and test that it
// matches where topAt stops returning a height along +x.

#include "game.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

#include <cmath>

namespace {
const Dome kHill{0.0f, 0.0f, 4.0f, 0.0f, 2.0f, 3.0f};  // centre (0, 0, w=4), height 2, r 3
}

TEST_CASE("The centre of the centre slice is the summit", "[lesson-04]") {
    CHECK(kHill.topAt(0.0f, 0.0f, 4.0f) == Catch::Approx(2.0f));
}

TEST_CASE("Off-centre slices are lower and narrower", "[lesson-04]") {
    const float summitAtCentre = kHill.topAt(0.0f, 0.0f, 4.0f);
    const float summitTwoAway = kHill.topAt(0.0f, 0.0f, 6.0f);
    CHECK(summitTwoAway < summitAtCentre);

    // At dw = 2 the slice radius is sqrt(9 - 4) = 2.236: x = 2.2 is on the hill, 2.3 is not.
    CHECK(kHill.topAt(2.2f, 0.0f, 6.0f) != Dome::kNone);
    CHECK(kHill.topAt(2.3f, 0.0f, 6.0f) == Dome::kNone);
}

TEST_CASE("Beyond the radius in w the hill vanishes entirely", "[lesson-04]") {
    CHECK(kHill.topAt(0.0f, 0.0f, 7.1f) == Dome::kNone);
    CHECK(kHill.topAt(0.0f, 0.0f, 0.9f) == Dome::kNone);
}
