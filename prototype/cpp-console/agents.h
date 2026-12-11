// The warden's math, in C++: value iteration over a room graph and a particle
// belief over (x, z, w). The Godot game runs the same algorithms in
// agents/patrol_planner.gd and agents/belief.gd (specs/010, PRO-5 and PRO-6).
#pragma once

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <random>
#include <vector>

namespace agents {

// --- value iteration ----------------------------------------------------------

// Room i's neighbours. Staying put is always allowed and is not listed.
using Graph = std::vector<std::vector<int>>;

// One Bellman backup: V'(s) = max over a in {s} + neighbours(s) of r(a) + gamma V(a).
inline std::vector<double> backup(const std::vector<double>& values, const Graph& graph,
                                  const std::vector<double>& reward, double gamma) {
    std::vector<double> next(values.size());
    for (std::size_t s = 0; s < graph.size(); ++s) {
        double best = reward[s] + gamma * values[s];
        for (int a : graph[s]) {
            best = std::max(best, reward[a] + gamma * values[a]);
        }
        next[s] = best;
    }
    return next;
}

inline double supDistance(const std::vector<double>& a, const std::vector<double>& b) {
    double largest = 0.0;
    for (std::size_t i = 0; i < a.size(); ++i) {
        largest = std::max(largest, std::fabs(a[i] - b[i]));
    }
    return largest;
}

inline std::vector<double> valueIteration(const Graph& graph, const std::vector<double>& reward,
                                          double gamma, double tolerance = 1e-9,
                                          int maxSweeps = 100000) {
    std::vector<double> values(graph.size(), 0.0);
    for (int sweep = 0; sweep < maxSweeps; ++sweep) {
        std::vector<double> next = backup(values, graph, reward, gamma);
        const double change = supDistance(values, next);
        values = next;
        if (change < tolerance) {
            break;
        }
    }
    return values;
}

// The move that attains the max (staying wins ties).
inline int bestMove(int state, const std::vector<double>& values, const Graph& graph,
                    const std::vector<double>& reward, double gamma) {
    int bestAction = state;
    double best = reward[state] + gamma * values[state];
    for (int a : graph[state]) {
        const double q = reward[a] + gamma * values[a];
        if (q > best + 1e-12) {
            best = q;
            bestAction = a;
        }
    }
    return bestAction;
}

// --- particle belief ----------------------------------------------------------

struct Room {
    double x0, z0, x1, z1;
    bool contains(double x, double z) const { return x >= x0 && x <= x1 && z >= z0 && z <= z1; }
    double area() const { return (x1 - x0) * (z1 - z0); }
};

struct Particle {
    double x, z, w, weight;
};

class Belief {
public:
    static constexpr double kWMin = 0.0;
    static constexpr double kWMax = 8.0;
    static constexpr double kFloor = 1e-4;  // no single observation zeroes a guess

    Belief(std::vector<Room> rooms, std::size_t count, unsigned seed)
        : particles(count), rooms_(std::move(rooms)), rng_(seed) {
        resetUniform();
    }

    std::vector<Particle> particles;

    int roomOf(double x, double z) const {
        for (std::size_t i = 0; i < rooms_.size(); ++i) {
            if (rooms_[i].contains(x, z)) {
                return static_cast<int>(i);
            }
        }
        return -1;
    }

    void resetUniform() {
        double total = 0.0;
        for (const Room& room : rooms_) {
            total += room.area();
        }
        std::uniform_real_distribution<double> unit(0.0, 1.0);
        for (Particle& p : particles) {
            double pick = unit(rng_) * total;
            const Room* chosen = &rooms_.front();
            for (const Room& room : rooms_) {
                chosen = &room;
                pick -= room.area();
                if (pick <= 0.0) {
                    break;
                }
            }
            p.x = chosen->x0 + unit(rng_) * (chosen->x1 - chosen->x0);
            p.z = chosen->z0 + unit(rng_) * (chosen->z1 - chosen->z0);
            p.w = kWMin + unit(rng_) * (kWMax - kWMin);
            p.weight = 1.0 / static_cast<double>(particles.size());
        }
    }

    // Random walk in the plane and in w; a step that leaves the rooms is refused.
    void predict(double dt, double moveSigma = 2.5, double wSigma = 0.9) {
        std::normal_distribution<double> move(0.0, moveSigma * std::sqrt(dt));
        std::normal_distribution<double> shift(0.0, wSigma * std::sqrt(dt));
        for (Particle& p : particles) {
            const double nx = p.x + move(rng_);
            const double nz = p.z + move(rng_);
            if (roomOf(nx, nz) >= 0) {
                p.x = nx;
                p.z = nz;
            }
            p.w = std::clamp(p.w + shift(rng_), kWMin, kWMax);
        }
    }

    void observeSeen(double x, double z, double w, double sigmaPosition = 0.6, double sigmaW = 0.3) {
        for (Particle& p : particles) {
            const double d2 = (p.x - x) * (p.x - x) + (p.z - z) * (p.z - z);
            const double dw = p.w - w;
            p.weight *= kFloor + std::exp(-d2 / (2 * sigmaPosition * sigmaPosition)
                                          - dw * dw / (2 * sigmaW * sigmaW));
        }
    }

    // Heard: reweight by noisy distance and w. Not heard: Alis is not within radius.
    void observeHum(double ox, double oz, bool heard, double distanceHeard, double wHeard,
                    double radius, double sigmaDistance = 1.5, double sigmaW = 0.7) {
        for (Particle& p : particles) {
            const double distance = std::hypot(p.x - ox, p.z - oz);
            if (heard) {
                const double dd = distance - distanceHeard;
                const double dw = p.w - wHeard;
                p.weight *= kFloor + std::exp(-dd * dd / (2 * sigmaDistance * sigmaDistance)
                                              - dw * dw / (2 * sigmaW * sigmaW));
            } else if (distance < radius) {
                p.weight *= 0.02;
            }
        }
    }

    // Looked at a disc and did not see her: every guess inside it is scaled by
    // factor. n misses in a row multiply to factor^n, so the Godot kites apply
    // them as one call (agents/wrack_kite.gd, lesson 09's batching tests).
    void observeUnseenDisc(double ox, double oz, double radius, double factor = 0.05) {
        for (Particle& p : particles) {
            if (std::hypot(p.x - ox, p.z - oz) < radius) {
                p.weight *= factor;
            }
        }
    }

    // Back to a distribution; if every guess was ruled out, start over.
    bool normalize() {
        double total = 0.0;
        for (const Particle& p : particles) {
            total += p.weight;
        }
        if (!(total > 1e-280)) {
            resetUniform();
            return false;
        }
        for (Particle& p : particles) {
            p.weight /= total;
        }
        return true;
    }

    double effectiveSampleSize() const {
        double sumSquares = 0.0;
        for (const Particle& p : particles) {
            sumSquares += p.weight * p.weight;
        }
        return sumSquares > 0.0 ? 1.0 / sumSquares : 0.0;
    }

    // Systematic resampling: one random offset, evenly spaced pointers.
    void resample() {
        const std::size_t n = particles.size();
        const double step = 1.0 / static_cast<double>(n);
        std::uniform_real_distribution<double> unit(0.0, step);
        double pointer = unit(rng_);
        double cumulative = particles[0].weight;
        std::size_t j = 0;
        std::vector<Particle> next(n);
        for (std::size_t i = 0; i < n; ++i) {
            while (pointer > cumulative && j < n - 1) {
                ++j;
                cumulative += particles[j].weight;
            }
            next[i] = particles[j];
            next[i].weight = step;
            pointer += step;
        }
        particles = std::move(next);
    }

    double massIn(std::size_t room) const {
        double mass = 0.0;
        for (const Particle& p : particles) {
            if (roomOf(p.x, p.z) == static_cast<int>(room)) {
                mass += p.weight;
            }
        }
        return mass;
    }

private:
    std::vector<Room> rooms_;
    std::mt19937 rng_;
};

}  // namespace agents
