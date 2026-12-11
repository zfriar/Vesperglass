// LESSON 10: drift and shear, or blocks that move in four dimensions
//
// Concept: a slice block exists only for w in its band [lo, hi]. Two motions
// make the Keep's tides and slanted spans:
//   drift: the whole band slides in w over time, lo(t) = lo + A sin(2 pi t / T + phase).
//          The band keeps its width; it is a tide you wait for.
//   shear: the block is slanted into w. Its place in space depends on the w
//          you see it at, offset = shear * (w - lo), with w held inside the
//          band. Shift your w and the block slides, carrying you with it.
// Both are exact functions of time or of w, so they can be checked to the
// last digit, here and in the game, against the same golden values.
//
// Read: motion.h.
// In the Godot game: SliceBlock.w_range_at (drift) and SliceBlock.shear_offset
// (shear). The Orrery's tides, the tide stone and Level One's ink span use them.
//
// Exercise: two tides with the same period but different phases. Write a test
// that finds the phase difference for which they never share any w.

#include "motion.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/generators/catch_generators_adapters.hpp>
#include <catch2/generators/catch_generators_random.hpp>

#include <cmath>
#include <fstream>
#include <sstream>
#include <string>

using motion::Band;
using motion::Drift;
using motion::Vec3d;

TEST_CASE("A tide keeps its width and comes back after one period", "[lesson-10][property]") {
    const Band base{2.0, 3.0};
    const Drift tide{1.5, 8.0, 0.4};
    const double t = GENERATE(take(50, random(0.0, 100.0)));
    const Band now = motion::driftedBand(base, tide, t);
    const Band later = motion::driftedBand(base, tide, t + tide.period);
    CHECK(now.hi - now.lo == Catch::Approx(1.0));
    CHECK(later.lo == Catch::Approx(now.lo).margin(1e-9));
}

TEST_CASE("A tide against a fixed band: a crossing window, not always open", "[lesson-10]") {
    // A ledge at w 3.5-4.5 and a tide stone at w 1-2 that swings 2 either way.
    const Band ledge{3.5, 4.5};
    const Band stone{1.0, 2.0};
    const Drift tide{2.0, 8.0, 0.0};
    int open = 0;
    const int samples = 800;
    for (int i = 0; i < samples; ++i) {
        const double t = tide.period * i / samples;
        open += motion::overlap(motion::driftedBand(stone, tide, t), ledge) ? 1 : 0;
    }
    // Shared w only near the top of the swing: the player must time it.
    CHECK(open > 0);
    CHECK(open < samples / 3);
}

TEST_CASE("Shear carries a rider by shear times the shift, and stops at the band's ends", "[lesson-10]") {
    const Vec3d shear{1.2, 0.0, -0.5};
    const Band band{2.0, 4.0};
    const Vec3d before = motion::shearOffset(shear, band, 2.5);
    const Vec3d after = motion::shearOffset(shear, band, 3.25);
    CHECK(after.x - before.x == Catch::Approx(1.2 * 0.75));
    CHECK(after.z - before.z == Catch::Approx(-0.5 * 0.75));
    // Past either end the block holds still: no jump, no runaway.
    CHECK(motion::shearOffset(shear, band, 1.0).x == Catch::Approx(0.0));
    CHECK(motion::shearOffset(shear, band, 9.0).x == Catch::Approx(1.2 * 2.0));
}

TEST_CASE("Shear is continuous: a small shift moves the block a little", "[lesson-10][property]") {
    const Vec3d shear{2.0, 0.3, 0.0};
    const Band band{0.5, 3.5};
    const double w = GENERATE(take(50, random(0.0, 4.0)));
    const double step = 1e-3;
    const Vec3d a = motion::shearOffset(shear, band, w);
    const Vec3d b = motion::shearOffset(shear, band, w + step);
    CHECK(std::abs(b.x - a.x) <= 2.0 * step + 1e-12);
}

TEST_CASE("Golden values: the C++ model and the game give the same numbers", "[lesson-10]") {
    std::ifstream file(GOLDEN_MOTION_FILE);
    REQUIRE(file.good());
    std::string line;
    int checked = 0;
    while (std::getline(file, line)) {
        if (line.empty() || line[0] == '#') {
            continue;
        }
        std::istringstream in(line);
        std::string kind;
        in >> kind;
        if (kind == "drift") {
            double lo, hi, amplitude, period, phase, t, wantLo, wantHi;
            in >> lo >> hi >> amplitude >> period >> phase >> t >> wantLo >> wantHi;
            const Band got = motion::driftedBand({lo, hi}, {amplitude, period, phase}, t);
            CHECK(got.lo == Catch::Approx(wantLo).margin(1e-9));
            CHECK(got.hi == Catch::Approx(wantHi).margin(1e-9));
        } else if (kind == "shear") {
            double sx, sy, sz, lo, hi, w, x, y, z;
            in >> sx >> sy >> sz >> lo >> hi >> w >> x >> y >> z;
            const Vec3d got = motion::shearOffset({sx, sy, sz}, {lo, hi}, w);
            CHECK(got.x == Catch::Approx(x).margin(1e-9));
            CHECK(got.y == Catch::Approx(y).margin(1e-9));
            CHECK(got.z == Catch::Approx(z).margin(1e-9));
        }
        ++checked;
    }
    CHECK(checked >= 10);
}
