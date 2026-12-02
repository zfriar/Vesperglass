// LESSON 02: rotation happens in a plane, not around an axis
//
// Concept: in 4D you pick two axes and turn them into each other. There are
// C(4,2) = 6 planes: XY XZ XW YZ YW ZW. The three involving W have no 3D
// equivalent. Rotation keeps lengths and leaves the other two axes alone.
//
// Read: vec4.h, rotateInPlane.
// In the Godot game: the Orrery's tesseract (_update_tesseract in main.gd)
// turns in the XW and ZW planes as you shift, then projects to 3D.
//
// Exercise: rotate the 16 corners of a unit tesseract by 30 degrees in XW and
// check every edge (corners that differ in exactly one axis) keeps length 1.

#include "vec4.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>

#include <cmath>
#include <utility>

namespace {
constexpr float kQuarterTurn = 1.5707963f;
}

TEST_CASE("A quarter turn in XW swaps x into w", "[lesson-02]") {
    const Vec4 r = rotateInPlane(Vec4{1.0f, 0.0f, 0.0f, 0.0f}, X, W, kQuarterTurn);
    CHECK(r.x == Catch::Approx(0.0f).margin(1e-6));
    CHECK(r.w == Catch::Approx(1.0f));
}

TEST_CASE("Rotation in a plane leaves the other two axes untouched", "[lesson-02]") {
    const Vec4 v{1.0f, 2.0f, 3.0f, 4.0f};
    const Vec4 r = rotateInPlane(v, X, W, 0.7f);
    CHECK(r.y == v.y);
    CHECK(r.z == v.z);
}

TEST_CASE("Every one of the six planes preserves length", "[lesson-02]") {
    const auto plane = GENERATE(std::pair{X, Y}, std::pair{X, Z}, std::pair{X, W},
                                std::pair{Y, Z}, std::pair{Y, W}, std::pair{Z, W});
    const Vec4 v{0.3f, -1.2f, 2.0f, 0.9f};
    const Vec4 r = rotateInPlane(v, plane.first, plane.second, 1.1f);
    CHECK(length(r) == Catch::Approx(length(v)));
}

TEST_CASE("Two half turns bring a point home", "[lesson-02]") {
    const Vec4 v{0.5f, 0.0f, -0.25f, 1.5f};
    const Vec4 r = rotateInPlane(rotateInPlane(v, Z, W, 3.14159265f), Z, W, 3.14159265f);
    CHECK(length(r - v) == Catch::Approx(0.0f).margin(1e-5));
}
