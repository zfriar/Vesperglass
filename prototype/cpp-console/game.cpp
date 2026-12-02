#include "game.h"

namespace {
constexpr float kGravity   = -25.f;
constexpr float kJumpSpeed = 11.f;   // apex = v^2 / (2g) = 2.42 units
constexpr float kMoveSpeed = 6.f;
constexpr float kWSpeed    = 5.f;    // moving through the 4th dimension

// Axis-by-axis collision: move along ONE axis, then if we now overlap a solid, snap back flush.
// Doing the axes separately is what lets you slide along walls. It works identically in 4D;
// the only change from a 3D platformer is the loop has four axes instead of three.
void resolveAgainstBox(Player& p, const Box4& s, int axis) {
    float v = p.vel[axis];
    if (v > 0) p.move(axis, s.min[axis] - p.box.max[axis]);       // hit its near face going +
    else if (v < 0) p.move(axis, s.max[axis] - p.box.min[axis]);  // hit its near face going -
    if (axis == Y) {
        if (v < 0) p.grounded = true;
        p.vel.y = 0;
    }
}

// The dome is a heightfield: "how high is the ground at this (x,z,w)?". If our feet are
// below that, we're standing in the hill, so lift us onto its surface.
void resolveAgainstDome(Player& p, const Dome& d) {
    Vec4 c = p.center();
    float top = d.topAt(c.x, c.z, c.w);
    if (top == Dome::kNone || p.box.min.y >= top) return;
    p.move(Y, top - p.box.min.y);
    if (p.vel.y < 0) p.vel.y = 0;
    p.grounded = true;
}
}  // namespace

void World::respawn() {
    Vec4 size = player.box.max - player.box.min;
    player.box = {spawn, spawn + size};
    player.vel = {};
}

void World::step(const Input& in, float dt) {
    Player& p = player;
    p.vel.x = in.x * kMoveSpeed;
    p.vel.z = in.z * kMoveSpeed;
    p.vel.w = in.w * kWSpeed;
    if (in.jump && p.grounded) p.vel.y = kJumpSpeed;
    p.vel.y += kGravity * dt;
    p.grounded = false;

    for (int axis : {X, Z, W, Y}) {
        p.move(axis, p.vel[axis] * dt);
        for (const Box4& s : solids)
            if (p.box.overlaps(s)) resolveAgainstBox(p, s, axis);
    }
    for (const Dome& d : domes) resolveAgainstDome(p, d);

    for (Gem& g : gems) {
        if (!g.taken && p.box.overlaps(g.box)) {
            g.taken = true;
            collected++;
            events.push_back("*** Gem stolen! (" + std::to_string(collected) + "/" + std::to_string(gems.size()) + ")");
            if (collected == (int)gems.size()) events.push_back("*** HEIST COMPLETE. Not a single door was opened.");
        }
    }

    Vec4 c = p.center();
    for (Zone& z : zones) {
        bool inside = true;
        for (int i = 0; i < 4; i++) inside = inside && c[i] > z.box.min[i] && c[i] < z.box.max[i];
        if (inside && !z.shown) { z.shown = true; events.push_back(z.message); }
    }

    if (p.box.min.y < -8.f) { respawn(); events.push_back("You fell out of the world. Back to the start."); }
}
