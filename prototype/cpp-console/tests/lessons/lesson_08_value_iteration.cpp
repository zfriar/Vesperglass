// LESSON 08: value iteration, or how the warden decides where to walk
//
// Concept: a Markov decision process has states, actions and rewards. Here the
// states are rooms, an action is "stay" or "go to a neighbour", and arriving in
// a room earns the probability that Sera is there. V(s) is the best total
// discounted reward from s. The Bellman backup
//     V'(s) = max over a of  r(a) + gamma V(a)
// is a contraction when gamma < 1: it pulls any two guesses at V closer by a
// factor of gamma. Repeat it and every starting guess converges to the same
// fixed point V*. Acting greedily on V* is the optimal plan.
//
// Read: agents.h (backup, valueIteration, bestMove).
// In the Godot game: agents/patrol_planner.gd plans the Lamplighter's rounds,
// with the belief from lesson 09 as the reward.
//
// Exercise: set gamma to 0 and to 0.99 in the corridor test below. Which
// warden is short-sighted, and which walks past a likely room to reach a
// likelier one further on?

#include "agents.h"

#include <catch2/catch_approx.hpp>
#include <catch2/catch_test_macros.hpp>
#include <catch2/generators/catch_generators.hpp>
#include <catch2/generators/catch_generators_adapters.hpp>
#include <catch2/generators/catch_generators_random.hpp>

#include <random>

using agents::Graph;

TEST_CASE("A room worth staying in is worth 1 / (1 - gamma)", "[lesson-08]") {
    // Two rooms; Sera is certainly in room 1. Staying there forever earns
    // 1 + gamma + gamma^2 + ... = 1 / (1 - gamma).
    const Graph graph{{1}, {0}};
    const std::vector<double> reward{0.0, 1.0};
    const double gamma = 0.9;
    const auto values = agents::valueIteration(graph, reward, gamma);
    CHECK(values[1] == Catch::Approx(10.0).margin(1e-6));
    // From room 0, stepping in earns r(1) + gamma V(1) = 1 + 9: the reward is paid
    // on arrival, so being one step away is worth as much as being there.
    CHECK(values[0] == Catch::Approx(reward[1] + gamma * values[1]).margin(1e-6));
}

TEST_CASE("The warden walks toward where Sera probably is", "[lesson-08]") {
    // A corridor 0 - 1 - 2 - 3 with the reward at the far end.
    const Graph graph{{1}, {0, 2}, {1, 3}, {2}};
    const std::vector<double> reward{0.0, 0.1, 0.0, 0.9};
    const double gamma = 0.9;
    const auto values = agents::valueIteration(graph, reward, gamma);
    CHECK(agents::bestMove(0, values, graph, reward, gamma) == 1);
    CHECK(agents::bestMove(1, values, graph, reward, gamma) == 2);  // past the small reward
    CHECK(agents::bestMove(3, values, graph, reward, gamma) == 3);
}

TEST_CASE("The Bellman backup is a gamma-contraction", "[lesson-08][property]") {
    const int seed = GENERATE(take(300, random(0, 1000000)));
    std::mt19937 rng(static_cast<unsigned>(seed));
    std::uniform_real_distribution<double> unit(0.0, 1.0);
    const int n = 1 + static_cast<int>(unit(rng) * 7);
    Graph graph(n);
    for (int i = 0; i < n; ++i) {
        for (int j = i + 1; j < n; ++j) {
            if (unit(rng) < 0.4) {
                graph[i].push_back(j);
                graph[j].push_back(i);
            }
        }
    }
    std::vector<double> reward(n), a(n), b(n);
    for (int i = 0; i < n; ++i) {
        reward[i] = unit(rng);
        a[i] = 100 * unit(rng) - 50;
        b[i] = 100 * unit(rng) - 50;
    }
    const double gamma = 0.99 * unit(rng);
    const double before = agents::supDistance(a, b);
    const double after = agents::supDistance(agents::backup(a, graph, reward, gamma),
                                             agents::backup(b, graph, reward, gamma));
    CHECK(after <= gamma * before + 1e-9);
}

TEST_CASE("Value iteration ends at a fixed point", "[lesson-08][property]") {
    const double gamma = GENERATE(0.0, 0.5, 0.9, 0.95);
    const Graph graph{{1, 2}, {0, 3}, {0, 3}, {1, 2, 4}, {3}};
    const std::vector<double> reward{0.05, 0.1, 0.2, 0.15, 0.5};
    const auto values = agents::valueIteration(graph, reward, gamma);
    CHECK(agents::supDistance(values, agents::backup(values, graph, reward, gamma)) < 1e-7);
}
