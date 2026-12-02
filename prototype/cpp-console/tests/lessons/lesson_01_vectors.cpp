// LESSON 01: a point in four dimensions
//
// Concept: a 4D point is just one more number. x, y (up) and z are the space you
// know; w is the fourth axis. Everything you do with 3D vectors (add, scale,
// dot, length) works the same way with one more term.
//
// Read: vec4.h (Vec4, operator[], dot, length).
// In the Godot game: the player's position is a Vector3 plus `current_w` in main.gd.
//
// Exercise: add a test that a vector of length 2 along w, scaled by 0.5, has length 1.
// Then write `distance(a, b)` in vec4.h and test that it ignores no axis.

#include "vec4.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>

TEST_CASE("Axes can be read by name or by index", "[lesson-01]") {
    Vec4 p{1.0f, 2.0f, 3.0f, 4.0f};
    CHECK(p[X] == p.x);
    CHECK(p[Y] == p.y);
    CHECK(p[Z] == p.z);
    CHECK(p[W] == p.w);

    p[W] = 7.0f;  // writing through the index changes the named field
    CHECK(p.w == 7.0f);
}

TEST_CASE("Vector arithmetic is the 3D rules with one more term", "[lesson-01]") {
    const Vec4 a{1.0f, 0.0f, 0.0f, 2.0f};
    const Vec4 b{0.0f, 3.0f, 0.0f, -2.0f};
    const Vec4 sum = a + b;
    CHECK(sum.w == 0.0f);
    CHECK(sum.y == 3.0f);
    CHECK(dot(a, b) == Catch::Approx(-4.0f));  // only w contributes
}

TEST_CASE("Length uses all four axes (Pythagoras, once more)", "[lesson-01]") {
    // 1-1-1-1: the corner of a unit tesseract is exactly 2 from its origin.
    CHECK(length(Vec4{1.0f, 1.0f, 1.0f, 1.0f}) == Catch::Approx(2.0f));
    // A step purely in w is a real distance, even though you cannot see it.
    CHECK(length(Vec4{0.0f, 0.0f, 0.0f, 3.0f}) == Catch::Approx(3.0f));
}
