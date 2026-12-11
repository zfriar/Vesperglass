#pragma once
// Drift and shear: how a slice block moves. These mirror the Godot game's
// SliceBlock.w_range_at (drift) and SliceBlock.shear_offset (shear), and the
// golden values in tests/golden/motion.txt hold both to the same numbers.
#include <algorithm>
#include <cmath>

namespace motion {

constexpr double kTau = 6.283185307179586;

// A block's band of w: it exists (is solid, is seen) only for w in [lo, hi].
struct Band {
    double lo, hi;
};

// A tide: the whole band slides back and forth in w over time.
struct Drift {
    double amplitude = 0.0;  // how far the band slides, in w
    double period = 8.0;     // seconds for one swing there and back
    double phase = 0.0;      // where in the swing it starts, in radians
};

// The band at time t: w_min(t) = w_min + A sin(2 pi t / T + phase). The band
// moves as one piece, so its width never changes.
inline Band driftedBand(Band base, Drift drift, double t) {
    const double slide = drift.amplitude * std::sin(kTau * t / std::max(drift.period, 0.5) + drift.phase);
    return {base.lo + slide, base.hi + slide};
}

// Two bands share some w (open intervals, as SliceBlock.w_intersects).
inline bool overlap(Band a, Band b) { return a.lo < b.hi && a.hi > b.lo; }

struct Vec3d {
    double x = 0.0, y = 0.0, z = 0.0;
};

// Shear: a block slanted into w. Its place in space is a linear function of
// the w you see it at: offset = shear * (w - lo), with w held inside the band,
// so the block stops sliding at either end of its band.
inline Vec3d shearOffset(Vec3d shear, Band band, double w) {
    const double along = std::clamp(w, band.lo, band.hi) - band.lo;
    return {shear.x * along, shear.y * along, shear.z * along};
}

}  // namespace motion
