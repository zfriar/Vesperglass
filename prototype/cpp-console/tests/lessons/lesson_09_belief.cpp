// LESSON 09: belief, or how a warden that cannot see w still finds you
//
// Concept: the warden cannot observe Alis's state (x, z, w) directly. It keeps
// a belief: a probability distribution over states, represented by particles
// (weighted guesses). Bayes' rule, one observation at a time:
//     posterior(s) is proportional to likelihood(observation | s) * prior(s)
// predict() spreads the guesses (Alis may have moved or shifted); each
// observation multiplies weights by its likelihood; normalize() divides by the
// total, so the weights stay a distribution. Not seeing or not hearing her is
// an observation too. Resampling copies heavy guesses and drops light ones, so
// the particles stay where the probability is.
//
// Read: agents.h (Belief).
// In the Godot game: agents/belief.gd is the Lamplighter's belief; its sight
// only works inside its lantern's band of w, so shifting really does hide you.
//
// Batching: the Godot kites update their belief at 20 Hz, not every frame.
// Misses batch exactly: n misses scale a guess by factor^n, in one call.
// Sightings do not: each likelihood is floor + exp(...), and a product of
// sums is not one sum, so each sighting is applied by itself.
//
// Exercise: add observeUnseenCone (the lantern lit a cone and found nothing)
// and a test that it drains the lit room. Compare with agents/belief.gd.

#include "agents.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/generators/catch_generators_adapters.hpp>
#include <catch2/generators/catch_generators_random.hpp>

#include <numeric>
#include <random>

using agents::Belief;
using agents::Room;

namespace {
double totalWeight(const Belief& belief) {
    double total = 0.0;
    for (const auto& p : belief.particles) {
        total += p.weight;
    }
    return total;
}
const std::vector<Room> kTwoRooms{{0, 0, 10, 10}, {10, 0, 20, 10}};
}  // namespace

TEST_CASE("Knowing nothing: the guesses split by area", "[lesson-09]") {
    Belief belief(kTwoRooms, 4000, 1);
    CHECK(belief.massIn(0) == Catch::Approx(0.5).margin(0.05));
    CHECK(totalWeight(belief) == Catch::Approx(1.0));
}

TEST_CASE("A sighting pulls the belief onto Alis", "[lesson-09]") {
    Belief belief(kTwoRooms, 1000, 2);
    for (int i = 0; i < 4; ++i) {
        belief.observeSeen(15, 5, 6.0);
        belief.normalize();
        belief.resample();
        belief.predict(0.1);
    }
    CHECK(belief.massIn(1) > 0.95);
}

TEST_CASE("Silence is evidence: no hum within earshot rules out the near room", "[lesson-09]") {
    Belief belief(kTwoRooms, 1000, 3);
    belief.observeHum(5, 5, false, 0, 0, 6.0);
    belief.normalize();
    CHECK(belief.massIn(0) < 0.2);
}

TEST_CASE("A belief stays a distribution, whatever it is told", "[lesson-09][property]") {
    const int seed = GENERATE(take(200, random(0, 1000000)));
    std::mt19937 rng(static_cast<unsigned>(seed));
    std::uniform_real_distribution<double> unit(0.0, 1.0);
    Belief belief(kTwoRooms, 50, static_cast<unsigned>(seed));
    for (int step = 0; step < 6; ++step) {
        const double x = 25 * unit(rng) - 2;
        const double z = 12 * unit(rng) - 1;
        switch (static_cast<int>(unit(rng) * 3)) {
            case 0: belief.observeSeen(x, z, 8 * unit(rng)); break;
            case 1: belief.observeHum(x, z, unit(rng) < 0.5, 15 * unit(rng), 8 * unit(rng), 12 * unit(rng)); break;
            default: belief.predict(unit(rng)); break;
        }
        belief.normalize();
        if (unit(rng) < 0.5) {
            belief.resample();
        }
        CHECK(totalWeight(belief) == Catch::Approx(1.0).margin(1e-9));
        for (const auto& p : belief.particles) {
            CHECK(p.weight >= 0.0);
            CHECK(belief.roomOf(p.x, p.z) >= 0);
            CHECK((p.w >= Belief::kWMin && p.w <= Belief::kWMax));
        }
        CHECK(belief.effectiveSampleSize() >= 1.0 - 1e-9);
        CHECK(belief.effectiveSampleSize() <= belief.particles.size() + 1e-9);
    }
}

TEST_CASE("Batching misses: n misses one by one equal one miss of factor^n", "[lesson-09]") {
    Belief oneByOne(kTwoRooms, 500, 7);
    Belief batched = oneByOne;  // the same guesses and the same random state
    const int misses = GENERATE(1, 3, 6);
    for (int i = 0; i < misses; ++i) {
        oneByOne.observeUnseenDisc(5, 5, 3.0);
    }
    batched.observeUnseenDisc(5, 5, 3.0, std::pow(0.05, misses));
    oneByOne.normalize();
    batched.normalize();
    for (std::size_t i = 0; i < oneByOne.particles.size(); ++i) {
        CHECK(batched.particles[i].weight == Catch::Approx(oneByOne.particles[i].weight).epsilon(1e-9));
    }
}

TEST_CASE("Sightings do not batch: the floor makes two sightings differ from one sharper one",
          "[lesson-09]") {
    // Two sightings at sigma give exp(-d2/sigma2) squared, plus floor terms;
    // one sighting at sigma / sqrt(2) gives the same exponential, but only one
    // floor. Far from her, where the exponential is gone, they differ: the
    // floor is squared in one, not in the other.
    Belief twice(kTwoRooms, 500, 9);
    Belief sharper = twice;
    twice.observeSeen(15, 5, 6.0);
    twice.observeSeen(15, 5, 6.0);
    sharper.observeSeen(15, 5, 6.0, 0.6 / std::sqrt(2.0), 0.3 / std::sqrt(2.0));
    twice.normalize();
    sharper.normalize();
    double largestGap = 0.0;
    for (std::size_t i = 0; i < twice.particles.size(); ++i) {
        largestGap = std::max(largestGap, std::abs(twice.particles[i].weight - sharper.particles[i].weight));
    }
    CHECK(largestGap > 1e-6);
}
